import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Keeps corner radii and font sizes on the scales in `AppRadius` and
/// `AppFontSize`. See design_system.md §2 and §3.
void main() {
  // Artwork with its own proportions, plus the files that define the scale.
  const exempt = {
    'app_radius.dart',
    'app_text_styles.dart',
    'polaroid_share_card.dart',
    'mw_studio_footer.dart',
    'genre_poster_collage.dart',
    'nav_icons.dart',
  };

  List<String> rawUses(RegExp pattern) {
    final found = <String>[];
    for (final file
        in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final name = file.uri.pathSegments.last;
      if (!name.endsWith('.dart') || exempt.contains(name)) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (!pattern.hasMatch(lines[i])) continue;
        final nearby = lines.sublist(i < 8 ? 0 : i - 8, i).join();
        // The "TM DB" logo tile.
        if (nearby.contains(r"'TM\nDB'")) continue;
        found.add('${file.path}:${i + 1}  ${lines[i].trim()}');
      }
    }
    return found;
  }

  test('corner radii use AppRadius', () {
    expect(rawUses(RegExp(r'Radius\.circular\(\s*(\d|AppSpacing)')), isEmpty);
  });

  test('font sizes use AppTextStyles or AppFontSize', () {
    expect(rawUses(RegExp(r'fontSize:\s*\d')), isEmpty);
  });

  test('labels on primary buttons use onPrimary', () {
    // `primary` is near-white in dark mode, so fixed white text disappears.
    final pattern = RegExp(
      r'backgroundColor: context\.primary,\s*'
      r'foregroundColor: (?!context\.onPrimary)',
    );
    final found = [
      for (final file
          in Directory('lib').listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('.dart') &&
            pattern.hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(found, isEmpty);
  });

  test('no emoji standing in for icons', () {
    // Older phones lack newer emoji, and none follow the theme. Messages people
    // send or receive (share text, notifications, logs) may have them.
    const allowed = {
      'share_card_service.dart',
      'notification_service.dart',
      'widget_service.dart',
    };
    final emoji = RegExp(
      r'[\u{1F300}-\u{1FAFF}\u{2728}\u{26A1}]',
      unicode: true,
    );
    final found = <String>[];
    for (final file
        in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final name = file.uri.pathSegments.last;
      if (!name.endsWith('.dart') || allowed.contains(name)) continue;
      for (final line in file.readAsLinesSync()) {
        if (!line.trim().startsWith('//') && emoji.hasMatch(line)) {
          found.add('${file.path}  ${line.trim()}');
        }
      }
    }
    expect(found, isEmpty);
  });
}
