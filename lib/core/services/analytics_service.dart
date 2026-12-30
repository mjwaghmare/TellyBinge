import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

/// Thin, test-safe wrapper around [FirebaseAnalytics].
///
/// Calls are swallowed on failure so telemetry can never crash a user flow or
/// break isolated widget/unit tests where Firebase is not initialized.
class AnalyticsService {
  AnalyticsService({this._analytics, this._logger});

  static AnalyticsService instance = AnalyticsService();

  FirebaseAnalytics? _analytics;
  final Future<void> Function(String name, Map<String, Object>? params)?
      _logger;

  FirebaseAnalytics? get _client {
    if (_analytics != null) return _analytics;
    try {
      _analytics = FirebaseAnalytics.instance;
      return _analytics;
    } catch (_) {
      return null;
    }
  }

  Future<void> logEvent(
    String name, {
    Map<String, Object>? parameters,
  }) async {
    try {
      if (_logger != null) {
        await _logger(name, parameters);
        return;
      }
      final client = _client;
      if (client == null) return;
      await client.logEvent(name: name, parameters: parameters);
    } catch (e) {
      debugPrint('AnalyticsService: failed to log $name: $e');
    }
  }

  // --- Onboarding funnel ---

  Future<void> logOnboardingStarted() => logEvent('onboarding_started');

  Future<void> logOnboardingSlideViewed(int index) => logEvent(
    'onboarding_slide_viewed',
    parameters: {'slide_index': index},
  );

  Future<void> logOnboardingSkipped({required int atSlide}) => logEvent(
    'onboarding_skipped',
    parameters: {'slide_index': atSlide},
  );

  Future<void> logOnboardingCompleted({required int genreCount}) => logEvent(
    'onboarding_completed',
    parameters: {'genre_count': genreCount},
  );

  Future<void> logNotifPromptResult({
    required String result,
    required String source,
  }) => logEvent(
    'notif_prompt_result',
    parameters: {'result': result, 'source': source},
  );

  // --- Auth & guest conversion ---

  Future<void> logAuthAttempt({required String method, required bool isGuest}) =>
      logEvent(
        'auth_attempt',
        parameters: {'method': method, 'from_guest': isGuest ? 1 : 0},
      );

  Future<void> logAuthSuccess({required String method}) =>
      logEvent('auth_success', parameters: {'method': method});

  Future<void> logAuthError({required String method, required bool isGuest}) =>
      logEvent(
        'auth_error',
        parameters: {'method': method, 'from_guest': isGuest ? 1 : 0},
      );

  Future<void> logGuestModeEntered() => logEvent('guest_mode_entered');

  Future<void> logGuestToAuthConverted({required String method}) =>
      logEvent('guest_to_auth_converted', parameters: {'method': method});

  // --- Core tracking ---

  Future<void> logShowTracked({required int showId}) =>
      logEvent('show_tracked', parameters: {'show_id': showId});

  Future<void> logEpisodeMarkedWatched({
    required int showId,
    required String episodeKey,
  }) => logEvent(
    'episode_marked_watched',
    parameters: {'show_id': showId, 'episode_key': episodeKey},
  );

  Future<void> logMovieMarkedWatched({required int movieId}) =>
      logEvent('movie_marked_watched', parameters: {'movie_id': movieId});

  Future<void> logCustomListCreated() => logEvent('custom_list_created');

  // --- Search health ---

  Future<void> logSearchExecuted({
    required String mediaType,
    required int queryLength,
    required bool hasLanguageFilter,
  }) => logEvent(
    'search_executed',
    parameters: {
      'media_type': mediaType,
      'query_length': queryLength,
      'has_language_filter': hasLanguageFilter ? 1 : 0,
    },
  );

  Future<void> logSearchZeroResults({
    required String mediaType,
    required bool hasLanguageFilter,
  }) => logEvent(
    'search_zero_results',
    parameters: {
      'media_type': mediaType,
      'has_language_filter': hasLanguageFilter ? 1 : 0,
    },
  );

  Future<void> logSearchError({required String mediaType}) =>
      logEvent('search_error', parameters: {'media_type': mediaType});

  Future<void> logSearchResultTapped({
    required String mediaType,
    required int position,
  }) => logEvent(
    'search_result_tapped',
    parameters: {'media_type': mediaType, 'position': position},
  );

  // --- Retention & notifications ---

  Future<void> logNotificationOpened({required String targetType}) => logEvent(
    'notification_opened',
    parameters: {'target_type': targetType},
  );

  Future<void> logDeepLinkOpened({required String targetType}) => logEvent(
    'deep_link_opened',
    parameters: {'target_type': targetType},
  );

  Future<void> logWidgetActionCompleted({required String action}) => logEvent(
    'widget_action_completed',
    parameters: {'action': action},
  );
}
