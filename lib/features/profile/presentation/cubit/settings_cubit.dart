import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/constants/app_storage_keys.dart';
import '../../../../core/constants/firestore_collections.dart';
import '../../../../core/network/tmdb_client.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/services/notification_service.dart';
import '../../../onboarding/data/onboarding_storage.dart';

class SettingsState extends Equatable {
  final bool allowAdultContent;
  /// The user wants alerts. Only [alertsOn] says whether they can arrive.
  final bool notificationsEnabled;

  /// The phone refuses this app's notifications, so no alert can arrive.
  final bool notificationsBlocked;
  final bool notify1HourBefore;
  final bool notify1DayBefore;
  final bool resetOnboarding;
  final bool hapticsEnabled;
  final bool reducedMotion;
  final List<String> preferredGenres;

  const SettingsState({
    this.allowAdultContent = false,
    this.notificationsEnabled = false,
    this.notificationsBlocked = false,
    this.notify1HourBefore = false,
    this.notify1DayBefore = false,
    this.resetOnboarding = false,
    this.hapticsEnabled = true,
    this.reducedMotion = false,
    this.preferredGenres = const [],
  });

  bool get alertsOn => notificationsEnabled && !notificationsBlocked;

  SettingsState copyWith({
    bool? allowAdultContent,
    bool? notificationsEnabled,
    bool? notificationsBlocked,
    bool? notify1HourBefore,
    bool? notify1DayBefore,
    bool? resetOnboarding,
    bool? hapticsEnabled,
    bool? reducedMotion,
    List<String>? preferredGenres,
  }) {
    return SettingsState(
      allowAdultContent: allowAdultContent ?? this.allowAdultContent,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      notificationsBlocked: notificationsBlocked ?? this.notificationsBlocked,
      notify1HourBefore: notify1HourBefore ?? this.notify1HourBefore,
      notify1DayBefore: notify1DayBefore ?? this.notify1DayBefore,
      resetOnboarding: resetOnboarding ?? this.resetOnboarding,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      preferredGenres: preferredGenres ?? this.preferredGenres,
    );
  }

  @override
  List<Object> get props => [
    allowAdultContent,
    notificationsEnabled,
    notificationsBlocked,
    notify1HourBefore,
    notify1DayBefore,
    resetOnboarding,
    hapticsEnabled,
    reducedMotion,
    preferredGenres,
  ];
}

class SettingsCubit extends Cubit<SettingsState> {
  final SharedPreferences prefs;
  final TmdbClient tmdbClient;
  static const String _adultContentKey = AppStorageKeys.allowAdultContent;
  static const String _notificationsEnabledKey =
      AppStorageKeys.notificationsEnabled;
  static const String _notify1HourBeforeKey =
      AppStorageKeys.notify1HourBefore;
  static const String _notify1DayBeforeKey =
      AppStorageKeys.notify1DayBefore;
  static const String _hapticsEnabledKey =
      AppStorageKeys.hapticsEnabled;
  static const String _reducedMotionKey =
      AppStorageKeys.reducedMotionEnabled;
  static const String _preferredGenresKey =
      AppStorageKeys.preferredGenres;
  final FirebaseFirestore? firestore;
  final FirebaseAuth? firebaseAuth;
  final NotificationService _notifications;

  /// True while the system permission dialog is up.
  bool _isAskingPermission = false;

  SettingsCubit({
    required this.prefs,
    required this.tmdbClient,
    this.firestore,
    this.firebaseAuth,
    NotificationService? notificationService,
  }) : _notifications = notificationService ?? NotificationService(),
       super(const SettingsState()) {
    _loadSettings();
  }

  void _loadSettings() {
    final allowAdult = prefs.getBool(_adultContentKey) ?? false;
    final notificationsEnabled =
        prefs.getBool(_notificationsEnabledKey) ?? false;
    final notify1HourBefore = prefs.getBool(_notify1HourBeforeKey) ?? false;
    final notify1DayBefore = prefs.getBool(_notify1DayBeforeKey) ?? false;
    final hasSeenOnboarding = prefs.getBool(OnboardingStorage.seenKey) ?? false;
    final hapticsEnabled = prefs.getBool(_hapticsEnabledKey) ?? true;
    final reducedMotion = prefs.getBool(_reducedMotionKey) ?? false;
    final preferredGenres =
        prefs.getStringList(_preferredGenresKey) ?? const [];

    tmdbClient.allowAdultContent = allowAdult;
    AppHaptics.isEnabled = hapticsEnabled;
    emit(
      SettingsState(
        allowAdultContent: allowAdult,
        notificationsEnabled: notificationsEnabled,
        notify1HourBefore: notify1HourBefore,
        notify1DayBefore: notify1DayBefore,
        resetOnboarding: !hasSeenOnboarding,
        hapticsEnabled: hapticsEnabled,
        reducedMotion: reducedMotion,
        preferredGenres: preferredGenres,
      ),
    );
  }

  Future<void> toggleHaptics(bool value) async {
    await prefs.setBool(_hapticsEnabledKey, value);
    AppHaptics.isEnabled = value;
    emit(state.copyWith(hapticsEnabled: value));
  }

  Future<void> toggleReducedMotion(bool value) async {
    await prefs.setBool(_reducedMotionKey, value);
    emit(state.copyWith(reducedMotion: value));
  }

  Future<void> toggleAdultContent(bool value) async {
    await prefs.setBool(_adultContentKey, value);
    tmdbClient.allowAdultContent = value;
    emit(state.copyWith(allowAdultContent: value));
  }

  Future<void> toggleNotifications(bool value) async {
    if (value) {
      if (_isAskingPermission) return;
      _isAskingPermission = true;
      final bool granted;
      try {
        granted = await _notifications.requestPermissions();
      } finally {
        _isAskingPermission = false;
      }
      if (!granted) {
        // The saved choice stays as it was: off stays off, and alerts turned
        // on before the phone blocked them come back once it allows them.
        emit(state.copyWith(notificationsBlocked: true));
        await _notifications.reconcile(force: true);
        return;
      }
    }
    await prefs.setBool(_notificationsEnabledKey, value);
    emit(
      state.copyWith(notificationsEnabled: value, notificationsBlocked: false),
    );
    // Reconcile either way: switching off cancels everything, switching back on
    // rebuilds from the watchlists already submitted. Without this, re-enabling
    // left the user with nothing pending until a watchlist stream happened to
    // emit. Forced because the desired titles haven't changed — only what they
    // expand into has.
    await _notifications.reconcile(force: true);
  }

  /// Compares the saved choice with what the phone allows, which the user can
  /// change there at any time. Allowing alerts again turns them back on.
  Future<void> refreshNotificationAccess() async {
    // With alerts simply off, a missing permission isn't a block: the phone may
    // never have asked.
    bool isRelevant() =>
        !isClosed &&
        !_isAskingPermission &&
        (state.notificationsEnabled || state.notificationsBlocked);

    if (!isRelevant()) return;
    final bool allowed;
    try {
      allowed = await _notifications.hasSystemPermission();
    } catch (_) {
      return;
    }
    if (!isRelevant() || allowed != state.notificationsBlocked) return;

    if (allowed) await prefs.setBool(_notificationsEnabledKey, true);
    if (isClosed) return;
    emit(
      state.copyWith(
        notificationsEnabled: allowed ? true : null,
        notificationsBlocked: !allowed,
      ),
    );
    await _notifications.reconcile(force: true);
  }

  /// Returns false if the phone's notification settings couldn't be opened.
  Future<bool> openPhoneNotificationSettings() async {
    try {
      return await _notifications.openSystemSettings();
    } catch (_) {
      return false;
    }
  }

  Future<void> toggleNotify1HourBefore(bool value) async {
    await prefs.setBool(_notify1HourBeforeKey, value);
    emit(state.copyWith(notify1HourBefore: value));
    // Turning this off has to actively cancel the hour-before alerts already
    // scheduled, not just stop creating new ones.
    await _notifications.reconcile(force: true);
  }

  Future<void> toggleNotify1DayBefore(bool value) async {
    await prefs.setBool(_notify1DayBeforeKey, value);
    emit(state.copyWith(notify1DayBefore: value));
    await _notifications.reconcile(force: true);
  }

  Future<void> toggleResetOnboarding(bool value) async {
    await prefs.setBool(OnboardingStorage.seenKey, !value);
    emit(state.copyWith(resetOnboarding: value));
  }

  Future<void> setPreferredGenres(
    List<String> genres, {
    bool syncToFirestore = true,
  }) async {
    await prefs.setStringList(_preferredGenresKey, genres);
    emit(state.copyWith(preferredGenres: genres));

    if (syncToFirestore) {
      try {
        final auth = firebaseAuth ?? FirebaseAuth.instance;
        final uid = auth.currentUser?.uid;
        if (uid != null && uid.isNotEmpty) {
          final db = firestore ?? FirebaseFirestore.instance;
          unawaited(
            db
                .collection(FirestoreCollections.users)
                .doc(uid)
                .set({'preferredGenres': genres}, SetOptions(merge: true))
                .catchError((_) {}),
          );
        }
      } catch (_) {
        // Safe offline / network failure handling
      }
    }
  }
}
