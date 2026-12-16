import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/widgets/meta_dot.dart';

void main() {
  testWidgets('the dot is drawn but not read aloud', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Row(children: [Text('8.8'), MetaDot(), Text('2024')]),
      ),
    );
    expect(find.text('•'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('•')), findsNothing);
    handle.dispose();
  });

  test('joined lines read without symbols', () {
    expect(spokenMeta('2022 • Movie • ★ 8.8'), '2022, Movie, Rated 8.8');
  });
}
