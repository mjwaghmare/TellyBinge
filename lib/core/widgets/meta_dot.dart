import 'package:flutter/material.dart';

/// The "•" between two facts on a line. Screen readers skip it, so a card
/// reads "Rated 8.8 out of 10, May 2026" with no "bullet" in between.
class MetaDot extends StatelessWidget {
  const MetaDot({super.key, this.style, this.spaced = false});

  final TextStyle? style;

  /// Adds a space each side, for rows without their own gaps.
  final bool spaced;

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: Text(spaced ? ' • ' : '•', style: style));
}

/// How to read aloud a line built as one string, such as
/// "2022 • Movie • ★ 8.8".
String spokenMeta(String line) =>
    line.replaceAll(' • ', ', ').replaceAll('★ ', 'Rated ');
