import 'package:flutter/material.dart';

import 'app_empty_state.dart';
import 'app_nav_buttons.dart';

/// Shown for a link or route the app doesn't know.
class PageNotFound extends StatelessWidget {
  const PageNotFound({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton()),
      body: SafeArea(
        child: AppEmptyState(
          icon: Icons.link_off_rounded,
          title: 'Page not found',
          body: 'This link doesn\'t lead anywhere in PopVerse.',
          primaryLabel: 'Go to home',
          onPrimary: () =>
              Navigator.of(context).popUntil((route) => route.isFirst),
        ),
      ),
    );
  }
}
