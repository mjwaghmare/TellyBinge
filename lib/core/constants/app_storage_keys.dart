/// Centralized keys for local storage (SharedPreferences).
class AppStorageKeys {
  AppStorageKeys._();

  // Onboarding & Auth
  static const String hasSeenOnboarding = 'has_seen_onboarding';
  static const String isGuestMode = 'is_guest_mode';
  static const String preferredGenres = 'preferred_genres';
  static const String pendingOnboardingGenresSync =
      'pending_onboarding_genres_sync';
  static const String exploreGenreNudgeDismissed =
      'explore_genre_nudge_dismissed';

  // Settings & Preferences
  static const String notificationsEnabled = 'notifications_enabled';
  static const String notify1HourBefore = 'notify_1_hour_before';
  static const String notify1DayBefore = 'notify_1_day_before';
  static const String selectedAppIcon = 'selected_app_icon';
  static const String hapticsEnabled = 'haptics_enabled';
  static const String reducedMotionEnabled = 'reduced_motion_enabled';

  // Notification Service State
  static const String hasUnreadNotifications = 'has_unread_notifications';
  static const String hasPromptedPostTrackNotifications =
      'has_prompted_post_track_notifications';
  static const String scheduledNotificationsRegistry =
      'scheduled_notifications_registry';
  static const String receivedNotificationsHistory =
      'received_notifications_history';
  static const String lastActiveTimezone = 'last_active_timezone';
  static const String appInstallTimestamp = 'app_install_timestamp';
  static const String reinstallReminderScheduled =
      'reinstall_reminder_scheduled';
  static const String reinstallReminderBuildTs = 'reinstall_reminder_build_ts';

  // Watchlist enrichment: "uid:showId" -> {at: last TMDB check (ISO-8601),
  // hash: watched-episodes hash}, kept on device so unchanged shows cost no
  // Firestore write or repeat TMDB request.
  static const String enrichmentCheckedAt = 'enrichment_checked_at';

  // App Update Snooze
  static const String updateSnoozedAt = 'app_update_snoozed_at';
  static const String updateSnoozedVersion = 'app_update_snoozed_version';

  // Achievements
  static const String unlockedAchievementsPrefix = 'unlocked_achievements_';

  /// Library tab: the status chip and sort chosen for each kind, kept
  /// between visits.
  static const String libraryShowProgress = 'library_show_progress';
  static const String libraryShowSort = 'library_show_sort';
  static const String libraryMovieProgress = 'library_movie_progress';
  static const String libraryMovieSort = 'library_movie_sort';
}
