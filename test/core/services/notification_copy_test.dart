import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/services/notification_service.dart';

void main() {
  test('generateTvNotificationContent rotates copy across consecutive episodes', () {
    final suffixes = <String>{};
    for (var ep = 1; ep <= 6; ep++) {
      final code = 'S01E0$ep';
      final (title, body) = NotificationService.generateTvNotificationContent(
        showId: 95396,
        showName: 'Severance',
        episodeCode: code,
      );
      expect(title, 'Severance · $code');
      // Strip the episode prefix so we compare only the rotating line template.
      suffixes.add(body.replaceFirst('Episode $code ', ''));
    }

    expect(suffixes.length, 6);
  });

  test('generateTvNotificationContent is deterministic for the same episode', () {
    final first = NotificationService.generateTvNotificationContent(
      showId: 95396,
      showName: 'Severance',
      episodeCode: 'S02E04',
    );
    final second = NotificationService.generateTvNotificationContent(
      showId: 95396,
      showName: 'Severance',
      episodeCode: 'S02E04',
    );

    expect(second, first);
  });
}
