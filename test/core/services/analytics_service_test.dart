import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/services/analytics_service.dart';

void main() {
  test('logs events with expected names and parameters via injected logger', () async {
    final logged = <(String, Map<String, Object>?)>[];
    final service = AnalyticsService(
      logger: (name, params) async => logged.add((name, params)),
    );

    await service.logOnboardingStarted();
    await service.logOnboardingSlideViewed(1);
    await service.logAuthSuccess(method: 'google');
    await service.logShowTracked(showId: 42);
    await service.logSearchExecuted(
      mediaType: 'tv',
      queryLength: 4,
      hasLanguageFilter: true,
    );
    await service.logNotificationOpened(targetType: 'show');

    final expected = <(String, Map<String, Object>?)>[
      ('onboarding_started', null),
      ('onboarding_slide_viewed', {'slide_index': 1}),
      ('auth_success', {'method': 'google'}),
      ('show_tracked', {'show_id': 42}),
      (
        'search_executed',
        {
          'media_type': 'tv',
          'query_length': 4,
          'has_language_filter': 1,
        },
      ),
      ('notification_opened', {'target_type': 'show'}),
    ];
    expect(logged, hasLength(expected.length));
    for (var i = 0; i < expected.length; i++) {
      expect(logged[i].$1, expected[i].$1);
      expect(logged[i].$2, expected[i].$2);
    }
  });

  test('swallows logger errors so telemetry never crashes flows', () async {
    final service = AnalyticsService(
      logger: (name, params) async => throw StateError('offline'),
    );

    await expectLater(service.logCustomListCreated(), completes);
  });
}
