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
  };

  // Emoji and the "TM DB" logo tile.
  const exemptLines = {
    'Text(flag, style: const TextStyle(fontSize: 20))',
    'Text(selected.flag, style: const TextStyle(fontSize: 14))',
  };

  List<String> rawUses(RegExp pattern, {Set<String> allow = const {}}) {
    final found = <String>[];
    for (final file
        in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final name = file.uri.pathSegments.last;
      if (!name.endsWith('.dart') || exempt.contains(name)) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (!pattern.hasMatch(lines[i])) continue;
        if (allow.any(lines[i].contains)) continue;
        final nearby = lines.sublist(i < 8 ? 0 : i - 8, i).join();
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
    expect(rawUses(RegExp(r'fontSize:\s*\d'), allow: exemptLines), isEmpty);
  });
}
