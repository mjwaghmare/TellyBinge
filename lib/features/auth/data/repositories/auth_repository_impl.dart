import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_storage_keys.dart';
import '../../../../core/constants/firestore_collections.dart';
import '../../domain/models/account_deletion.dart';
import '../../domain/models/user_model.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  final FirebaseFirestore _firestore;
  final SharedPreferences? prefs;

  AuthRepositoryImpl({
    FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
    FirebaseFirestore? firestore,
    this.prefs,
  }) : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
       _googleSignIn = googleSignIn ?? GoogleSignIn.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<UserModel?> get user {
    return _firebaseAuth.authStateChanges().asyncMap((firebaseUser) async {
      if (firebaseUser == null) return null;
      try {
        return await _getUserFromFirestore(firebaseUser.uid, firebaseUser);
      } catch (e) {
        return null;
      }
    });
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final firebaseUser = _firebaseAuth.currentUser;
    if (firebaseUser == null) return null;
    return await _getUserFromFirestore(firebaseUser.uid, firebaseUser);
  }

  bool _isGoogleSignInCanceled(Object e) {
    return e is GoogleSignInException &&
        e.code == GoogleSignInExceptionCode.canceled;
  }

  @override
  Future<UserModel?> signInWithGoogle() async {
    try {
      // Catch cancellation specifically at the authenticate() call site so
      // errors from later steps (_syncUserToFirestore) are never misclassified.
      final GoogleSignInAccount googleUser;
      try {
        googleUser = await _googleSignIn.authenticate();
      } on GoogleSignInException catch (e) {
        if (e.code == GoogleSignInExceptionCode.canceled) {
          return null;
        }
        rethrow;
      }
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;

      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: null,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential = await _firebaseAuth
          .signInWithCredential(credential);
      final User? firebaseUser = userCredential.user;

      if (firebaseUser == null) return null;

      // Sync user data to firestore
      return await _syncUserToFirestore(firebaseUser);
    } catch (e) {
      // Clear sign-in state so subsequent clicks are not blocked
      try {
        await _googleSignIn.signOut();
      } catch (_) {}
      throw Exception('Google Sign-In failed: $e');
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await Future.wait([_firebaseAuth.signOut(), _googleSignIn.signOut()]);
    } catch (e) {
      throw Exception('Sign-out failed: $e');
    }
  }

  Future<void> _reauthenticateWithGoogle(User user) async {
    final googleUser = await _googleSignIn.authenticate();
    final GoogleSignInAuthentication googleAuth = googleUser.authentication;
    final OAuthCredential credential = GoogleAuthProvider.credential(
      accessToken: null,
      idToken: googleAuth.idToken,
    );
    await user.reauthenticateWithCredential(credential);
  }

  /// Firebase refuses to delete an account whose last sign-in is older than
  /// about five minutes. Confirming who the user is before anything is
  /// erased means backing out leaves everything as it was.
  static const Duration _recentSignInWindow = Duration(minutes: 3);

  /// Documents deleted per batch (Firestore allows 500 writes per batch).
  static const int _deleteBatchSize = 300;

  /// Feedback comment queries run this many at a time.
  static const int _commentQueryConcurrency = 10;

  static const GetOptions _fromServer = GetOptions(source: Source.server);

  /// Longest any single server call may take. Firestore writes never fail
  /// when the connection drops; they wait for it, so without this a lost
  /// connection would leave the deletion spinning forever.
  static const Duration _callTimeout = Duration(seconds: 25);

  /// Extra time given to a sign-in deletion that missed [_callTimeout]
  /// before its outcome is treated as unknown.
  static const Duration _signInSettleTimeout = Duration(seconds: 60);

  static Future<T> _timed<T>(Future<T> call, String what) {
    debugPrint('[AccountDeletion] $what');
    return call.timeout(_callTimeout);
  }

  @override
  Future<void> deleteAccount({
    AccountDeletionProgressCallback? onProgress,
  }) async {
    final firebaseUser = _firebaseAuth.currentUser;
    if (firebaseUser == null) return;
    final uid = firebaseUser.uid;

    void report(AccountDeletionStep step, {int done = 0, int? total}) =>
        onProgress?.call(AccountDeletionProgress(step, done: done, total: total));

    report(AccountDeletionStep.verify);
    final lastSignIn = firebaseUser.metadata.lastSignInTime;
    if (lastSignIn == null ||
        DateTime.now().difference(lastSignIn) > _recentSignInWindow) {
      debugPrint('[AccountDeletion] confirming identity first');
      await _confirmIdentity(firebaseUser);
    }

    final userRef = _firestore.collection(FirestoreCollections.users).doc(uid);
    final run = _DeletionRun();
    Map<String, dynamic>? profileData;

    try {
      // Kept so the profile can be put back if the account itself can't be
      // deleted at the end: the app needs it to keep working.
      profileData = (await _timed(
        userRef.get(_fromServer),
        'reading profile',
      )).data();

      await _eraseCommunity(
        uid,
        run,
        (done, total) =>
            report(AccountDeletionStep.community, done: done, total: total),
      );

      const steps = <AccountDeletionStep, List<String>>{
        AccountDeletionStep.library: [
          FirestoreCollections.shows,
          FirestoreCollections.movies,
          _legacyWatchlist,
        ],
        AccountDeletionStep.history: [FirestoreCollections.history],
        AccountDeletionStep.lists: [FirestoreCollections.customLists],
        AccountDeletionStep.achievements: [FirestoreCollections.achievements],
      };
      for (final entry in steps.entries) {
        await _deleteCollections(
          userRef,
          entry.value,
          run,
          (done, total) => report(entry.key, done: done, total: total),
        );
      }

      report(AccountDeletionStep.account, total: 1);
      // Marked before sending: a write that times out still reaches the
      // server once the connection is back.
      run.dataRemoved = true;
      run.profileDeleteSent = true;
      await _timed(userRef.delete(), 'deleting profile');
      await _deleteAuthUser(firebaseUser);
      debugPrint('[AccountDeletion] account deleted');
      report(AccountDeletionStep.account, done: 1, total: 1);
    } catch (e) {
      // The account is still there: give it its profile back so the app
      // keeps working, and say whether anything is already gone. Skipped
      // when the sign-in deletion may still go through: a profile restored
      // then would outlive the account. Firestore applies writes in order,
      // so this lands after a profile delete that is still queued.
      if (run.profileDeleteSent && e is! _SignInDeletionUnresolved) {
        try {
          final data = profileData;
          if (data != null) {
            await _timed(userRef.set(data), 'restoring profile');
          } else {
            await _syncUserToFirestore(firebaseUser).timeout(_callTimeout);
          }
        } catch (_) {}
      }
      if (e is AccountDeletionFailed) {
        throw AccountDeletionFailed(
          reason: e.reason,
          dataRemoved: run.dataRemoved,
          cause: e.cause,
        );
      }
      if (e is _SignInDeletionUnresolved) {
        debugPrint('[AccountDeletion] sign-in deletion unresolved');
        throw AccountDeletionFailed(
          reason: AccountDeletionFailure.network,
          dataRemoved: true,
          cause: e,
        );
      }
      debugPrint('[AccountDeletion] stopped: $e');
      throw AccountDeletionFailed(
        reason: _failureReason(e),
        dataRemoved: run.dataRemoved,
        cause: e,
      );
    }

    // Clear the Google Sign-In session on this device. The account is
    // already gone, so this must never hold up the result.
    unawaited(
      _googleSignIn.signOut().then((_) {}, onError: (Object _) {}),
    );
  }

  /// Old builds kept the watchlist here; the rules still allow it.
  static const String _legacyWatchlist = 'watchlist';

  Future<void> _confirmIdentity(User user) async {
    try {
      await _reauthenticateWithGoogle(user);
    } catch (e) {
      if (_isGoogleSignInCanceled(e)) throw const AccountDeletionCancelled();
      throw AccountDeletionFailed(reason: _failureReason(e), cause: e);
    }
  }

  Future<void> _deleteAuthUser(User user) async {
    try {
      await _deleteSignIn(user);
    } on FirebaseAuthException catch (e) {
      if (e.code != 'requires-recent-login') rethrow;
      // Only reached if the deletion outlasted the recent sign-in window.
      debugPrint('[AccountDeletion] sign-in too old, confirming again');
      try {
        await _reauthenticateWithGoogle(user);
      } catch (reauthError) {
        throw AccountDeletionFailed(
          reason: _failureReason(reauthError),
          cause: reauthError,
        );
      }
      await _deleteSignIn(user);
    }
  }

  /// Deletes the sign-in account. A timeout doesn't stop the request, so on
  /// a slow answer this keeps waiting for the real result: a late success
  /// completes the deletion, a real failure is rethrown. If there is still
  /// no answer, the outcome is unknown and [_SignInDeletionUnresolved] is
  /// thrown, so the profile isn't restored over an account that may be gone.
  Future<void> _deleteSignIn(User user) async {
    final deletion = user.delete();
    try {
      await _timed(deletion, 'deleting sign-in');
    } on TimeoutException {
      debugPrint('[AccountDeletion] sign-in deletion slow, still waiting');
      try {
        await deletion.timeout(_signInSettleTimeout);
      } on TimeoutException {
        deletion.ignore();
        if (_firebaseAuth.currentUser == null) return;
        throw const _SignInDeletionUnresolved();
      }
    }
  }

  AccountDeletionFailure _failureReason(Object e) {
    if (e is TimeoutException) return AccountDeletionFailure.network;
    if (e is FirebaseAuthException) {
      if (e.code == 'user-mismatch') return AccountDeletionFailure.wrongAccount;
      if (e.code == 'network-request-failed') {
        return AccountDeletionFailure.network;
      }
    } else if (e is FirebaseException) {
      if (e.code == 'unavailable' || e.code == 'deadline-exceeded') {
        return AccountDeletionFailure.network;
      }
    }
    return AccountDeletionFailure.unknown;
  }

  /// Removes the user's comments, upvotes and posts from the feedback board,
  /// keeping comment and vote counts right on other people's posts.
  ///
  /// Comments are found post by post: a collection-group query would need a
  /// rule this project doesn't have. Media attached to posts lives on
  /// Cloudinary, which can only delete it with a server-side secret.
  Future<void> _eraseCommunity(
    String uid,
    _DeletionRun run,
    void Function(int done, int? total) report,
  ) async {
    report(0, null);
    final feedbacks = _firestore.collection(FirestoreCollections.feedbacks);
    final posts =
        (await _timed(feedbacks.get(_fromServer), 'reading feedback')).docs;

    final ownPosts = <DocumentReference<Map<String, dynamic>>>[];
    final votedPosts = <DocumentReference<Map<String, dynamic>>>[];
    final commentCounts = <String, int>{};
    for (final post in posts) {
      final data = post.data();
      commentCounts[post.id] = (data['commentCount'] as num?)?.toInt() ?? 0;
      if (data['userId'] == uid) {
        ownPosts.add(post.reference);
      } else if ((data['upvotedUserIds'] as List?)?.contains(uid) ?? false) {
        votedPosts.add(post.reference);
      }
    }

    final comments = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    for (var i = 0; i < posts.length; i += _commentQueryConcurrency) {
      final chunk = posts.skip(i).take(_commentQueryConcurrency);
      final results = await Future.wait(
        chunk.map(
          (post) => post.reference
              .collection(FirestoreCollections.comments)
              .where('userId', isEqualTo: uid)
              .get(_fromServer)
              .timeout(_callTimeout),
        ),
      );
      for (final result in results) {
        comments.addAll(result.docs);
      }
    }

    final ownIds = ownPosts.map((ref) => ref.id).toSet();
    final total = comments.length + votedPosts.length + ownPosts.length;
    var done = 0;
    report(done, total);

    for (final comment in comments) {
      final post = comment.reference.parent.parent!;
      final remaining = commentCounts[post.id] ?? 0;
      run.dataRemoved = true;
      if (ownIds.contains(post.id) || remaining <= 0) {
        // Own posts go below anyway; a count already at 0 can't go lower.
        await _timed(comment.reference.delete(), 'deleting comment');
      } else {
        try {
          final batch = _firestore.batch()
            ..delete(comment.reference)
            ..update(post, {'commentCount': FieldValue.increment(-1)});
          await _timed(batch.commit(), 'deleting comment');
          commentCounts[post.id] = remaining - 1;
        } on FirebaseException catch (e) {
          if (e.code != 'permission-denied') rethrow;
          await _timed(comment.reference.delete(), 'deleting comment');
        }
      }
      report(++done, total);
    }

    for (final post in votedPosts) {
      run.dataRemoved = true;
      await _timed(
        post.update({
          'votes': FieldValue.increment(-1),
          'upvotedUserIds': FieldValue.arrayRemove([uid]),
        }),
        'removing vote',
      );
      report(++done, total);
    }

    for (final post in ownPosts) {
      run.dataRemoved = true;
      await _timed(post.delete(), 'deleting post');
      report(++done, total);
    }
  }

  /// Deletes every document in the user's [names] subcollections, in
  /// batches. Firestore doesn't remove subcollections with their parent.
  Future<void> _deleteCollections(
    DocumentReference<Map<String, dynamic>> userRef,
    List<String> names,
    _DeletionRun run,
    void Function(int done, int? total) report,
  ) async {
    // Show this step as started while its documents are being counted.
    report(0, null);
    final collections = names.map(userRef.collection).toList();
    final counts = await Future.wait(
      collections.map(
        (c) async =>
            (await _timed(c.count().get(), 'counting ${c.id}')).count ?? 0,
      ),
    );
    var total = counts.fold<int>(0, (a, b) => a + b);
    var done = 0;
    report(done, total);

    for (final collection in collections) {
      while (true) {
        final page = await _timed(
          collection.limit(_deleteBatchSize).get(_fromServer),
          'reading ${collection.id}',
        );
        if (page.docs.isEmpty) break;
        final batch = _firestore.batch();
        for (final doc in page.docs) {
          batch.delete(doc.reference);
        }
        run.dataRemoved = true;
        await _timed(
          batch.commit(),
          'deleting ${page.docs.length} from ${collection.id}',
        );
        done += page.docs.length;
        // Something written since counting: keep the bar honest.
        if (done > total) total = done;
        report(done, total);
        if (page.docs.length < _deleteBatchSize) break;
      }
    }
  }

  Future<UserModel?> _getUserFromFirestore(String uid, [User? firebaseUser]) async {
    final currentFbUser = firebaseUser ?? _firebaseAuth.currentUser;
    bool hasAdminClaim = false;
    if (currentFbUser != null && currentFbUser.uid == uid) {
      try {
        final tokenResult = await currentFbUser.getIdTokenResult();
        hasAdminClaim = tokenResult.claims?['admin'] == true;
      } catch (_) {}
    }

    try {
      // 1. Try to fetch from local offline cache first (Instant startup)
      final doc = await _firestore
          .collection(FirestoreCollections.users)
          .doc(uid)
          .get(const GetOptions(source: Source.cache));
      if (doc.exists && doc.data() != null) {
        final user = UserModel.fromMap(doc.data()!, hasAdminClaim: hasAdminClaim);
        if (user.preferredGenres.isNotEmpty) {
          await prefs?.setStringList(AppStorageKeys.preferredGenres, user.preferredGenres);
        }
        return user;
      }
    } catch (_) {
      // Cache miss or local database not yet populated
    }

    try {
      // 2. Fallback to server if cache doesn't exist
      final doc = await _firestore.collection(FirestoreCollections.users).doc(uid).get();
      if (doc.exists && doc.data() != null) {
        final user = UserModel.fromMap(doc.data()!, hasAdminClaim: hasAdminClaim);
        if (user.preferredGenres.isNotEmpty) {
          await prefs?.setStringList(AppStorageKeys.preferredGenres, user.preferredGenres);
        }
        return user;
      }
      return null;
    } catch (e) {
      throw Exception('Failed to fetch user from database: $e');
    }
  }

  Future<UserModel> _syncUserToFirestore(User firebaseUser) async {
    bool hasAdminClaim = false;
    try {
      final tokenResult = await firebaseUser.getIdTokenResult();
      hasAdminClaim = tokenResult.claims?['admin'] == true;
    } catch (_) {}

    final docRef = _firestore.collection(FirestoreCollections.users).doc(firebaseUser.uid);
    final doc = await docRef.get();
    final userEmail = (firebaseUser.email ?? '').trim().toLowerCase();
    final fallbackAdmin = AppConstants.fallbackAdminEmail.trim().toLowerCase();
    final isFallbackAdmin = fallbackAdmin.isNotEmpty && userEmail == fallbackAdmin;
    final isAdminUser = hasAdminClaim || isFallbackAdmin;

    final hasPendingSync =
        prefs?.getBool(AppStorageKeys.pendingOnboardingGenresSync) ?? false;
    final localGenres = hasPendingSync
        ? (prefs?.getStringList(AppStorageKeys.preferredGenres) ?? const [])
        : const <String>[];

    if (!doc.exists) {
      // New user: persist preferred genres selected during onboarding
      final newUser = UserModel(
        uid: firebaseUser.uid,
        email: firebaseUser.email ?? '',
        displayName: firebaseUser.displayName ?? '',
        photoUrl: firebaseUser.photoURL ?? '',
        role: isAdminUser ? 'admin' : 'user',
        hasAdminClaim: hasAdminClaim,
        preferredGenres: localGenres,
      );
      await docRef.set(newUser.toMap());
      if (hasPendingSync) {
        await prefs?.remove(AppStorageKeys.pendingOnboardingGenresSync);
      }
      return newUser;
    } else {
      // Existing user: check if we should update display name, photo, or genres
      final existingUser = UserModel.fromMap(
        doc.data()!,
        hasAdminClaim: hasAdminClaim,
      );
      final assignedRole = isAdminUser ? 'admin' : existingUser.role;

      // Sync preferred genres:
      // If Firestore already has genres, hydrate local cache for this device.
      // If Firestore does NOT have genres, but user just completed onboarding on this device, push to Firestore.
      List<String> effectiveGenres = existingUser.preferredGenres;
      if (existingUser.preferredGenres.isNotEmpty) {
        await prefs?.setStringList(AppStorageKeys.preferredGenres, existingUser.preferredGenres);
      } else if (hasPendingSync && localGenres.isNotEmpty) {
        effectiveGenres = localGenres;
      }

      final updatedUser = existingUser.copyWith(
        displayName: firebaseUser.displayName ?? existingUser.displayName,
        photoUrl: firebaseUser.photoURL ?? existingUser.photoUrl,
        role: assignedRole,
        hasAdminClaim: hasAdminClaim,
        preferredGenres: effectiveGenres,
      );
      await docRef.update({
        'displayName': updatedUser.displayName,
        'photoUrl': updatedUser.photoUrl,
        if (isAdminUser && existingUser.role != 'admin') 'role': 'admin',
        if (existingUser.preferredGenres.isEmpty && hasPendingSync && localGenres.isNotEmpty)
          'preferredGenres': localGenres,
      });
      if (hasPendingSync) {
        await prefs?.remove(AppStorageKeys.pendingOnboardingGenresSync);
      }
      return updatedUser;
    }
  }
}

/// What an account deletion has sent so far. Set before each write goes
/// out, since a write that times out can still be applied later.
class _DeletionRun {
  bool dataRemoved = false;
  bool profileDeleteSent = false;
}

/// The sign-in deletion never answered, so it may or may not have happened.
class _SignInDeletionUnresolved implements Exception {
  const _SignInDeletionUnresolved();

  @override
  String toString() => 'Sign-in deletion did not answer.';
}
