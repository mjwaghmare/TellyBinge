/// The steps of deleting an account, in the order they run.
enum AccountDeletionStep {
  verify('Confirming it\'s you'),
  community('Feedback posts, comments & votes'),
  library('Shows, movies & watchlist'),
  history('Watch history'),
  lists('Custom lists'),
  achievements('Achievements'),
  account('Profile & sign-in');

  const AccountDeletionStep(this.label);

  final String label;
}

/// Where a running account deletion is: the current [step], and how many of
/// that step's items are gone ([done] of [total]; [total] is null while it is
/// still being counted).
class AccountDeletionProgress {
  final AccountDeletionStep step;
  final int done;
  final int? total;

  const AccountDeletionProgress(this.step, {this.done = 0, this.total});

  /// How far through this step it is, 0–1, or null when unknown.
  double? get stepFraction {
    final t = total;
    if (t == null) return null;
    if (t == 0) return 1;
    return (done / t).clamp(0.0, 1.0);
  }

  /// How far through the whole deletion it is, 0–1.
  double get overallFraction {
    final steps = AccountDeletionStep.values.length;
    return ((step.index + (stepFraction ?? 0)) / steps).clamp(0.0, 1.0);
  }
}

/// Called with each step of an account deletion as it runs.
typedef AccountDeletionProgressCallback =
    void Function(AccountDeletionProgress progress);

/// The user backed out of confirming who they are. Nothing was deleted.
class AccountDeletionCancelled implements Exception {
  const AccountDeletionCancelled();

  @override
  String toString() => 'Account deletion cancelled.';
}

/// Why an account deletion stopped.
enum AccountDeletionFailure {
  /// No connection, or Firestore was unavailable.
  network,

  /// The user picked a different Google account than the signed-in one.
  wrongAccount,

  /// Anything else.
  unknown,
}

/// The account could not be deleted. [dataRemoved] tells whether some of the
/// user's data was already erased before it stopped; the account itself is
/// still there either way, so trying again finishes the job.
class AccountDeletionFailed implements Exception {
  final AccountDeletionFailure reason;
  final bool dataRemoved;
  final Object? cause;

  const AccountDeletionFailed({
    this.reason = AccountDeletionFailure.unknown,
    this.dataRemoved = false,
    this.cause,
  });

  /// A plain-language explanation for the user.
  String get message {
    final what = switch (reason) {
      AccountDeletionFailure.network =>
        'We couldn\'t reach the server. Check your connection.',
      AccountDeletionFailure.wrongAccount =>
        'That\'s a different Google account. Pick the one you signed in with.',
      AccountDeletionFailure.unknown =>
        'Something went wrong while deleting your account.',
    };
    final state = dataRemoved
        ? 'Some of your data is already gone, but your account is still active. Try again to finish.'
        : 'Nothing was deleted. You can try again.';
    return '$what $state';
  }

  @override
  String toString() => 'Account deletion failed: ${cause ?? reason.name}';
}
