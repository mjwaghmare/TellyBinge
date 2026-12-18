import 'package:flutter/material.dart';

/// Poster artwork behind the screens a signed-out user sees (onboarding,
/// login, sign-in prompts).
///
/// [imagePath] is one ready-made picture of three staggered poster columns,
/// with see-through gaps. It fills the width and covers the top of the screen;
/// each screen lays a fade over it that is solid before the picture ends.
class PosterWall extends StatelessWidget {
  const PosterWall(this.imagePath, {super.key});

  final String imagePath;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      imagePath,
      fit: BoxFit.fitWidth,
      alignment: Alignment.topCenter,
      excludeFromSemantics: true,
    );
  }
}
