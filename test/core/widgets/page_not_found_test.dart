import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/widgets/page_not_found.dart';

void main() {
  testWidgets('an unknown route says so and leads home', (tester) async {
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        home: const Text('home'),
        onUnknownRoute: (settings) => MaterialPageRoute(
          settings: settings,
          builder: (_) => const PageNotFound(),
        ),
      ),
    );
    nav.currentState!.pushNamed('/nowhere');
    await tester.pumpAndSettle();
    expect(find.text('Page not found'), findsOneWidget);

    await tester.tap(find.text('Go to home'));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect(find.text('Page not found'), findsNothing);
  });
}
