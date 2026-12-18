import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/app/guest_tab_previews.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:popverse/features/auth/presentation/widgets/auth_required_view.dart';

import '../auth_guest_mode_test.dart' show MockAuthRepository;

void main() {
  final cases = <({String tab, Widget preview, String sample})>[
    (tab: 'Shows', preview: const ShowsGuestPreview(), sample: 'The Last of Us'),
    (tab: 'Movies', preview: const MoviesGuestPreview(), sample: 'Ford v Ferrari'),
    (tab: 'Profile', preview: const ProfileGuestPreview(), sample: 'Episodes watched'),
  ];

  Future<AuthCubit> pumpGuestTab(WidgetTester tester, Widget preview) async {
    tester.view.physicalSize = const Size(390, 844) * tester.view.devicePixelRatio;
    addTearDown(tester.view.reset);
    final cubit = AuthCubit(authRepository: MockAuthRepository());
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme(),
        home: BlocProvider<AuthCubit>.value(
          value: cubit,
          child: Scaffold(
            body: AuthRequiredView(
              title: 'Track TV Shows',
              subtitle: 'Never miss an episode.',
              features: const ['Checklist item'],
              preview: preview,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cubit;
  }

  for (final c in cases) {
    testWidgets('${c.tab}: real widgets drawn blurred behind the prompt', (tester) async {
      await pumpGuestTab(tester, c.preview);

      expect(tester.takeException(), isNull);
      expect(find.text(c.sample), findsWidgets, reason: 'the preview is built');
      expect(find.byType(ImageFiltered), findsOneWidget);
      expect(
        find.ancestor(of: find.text(c.sample).first, matching: find.byType(ImageFiltered)),
        findsOneWidget,
        reason: 'the sample sits under the blur',
      );

      // The prompt stays sharp and usable.
      expect(find.text('Continue with Google').hitTestable(), findsOneWidget);
      // The preview replaces the checklist card.
      expect(find.text('Checklist item'), findsNothing);
    });

    testWidgets('${c.tab}: preview is not tappable and not read aloud', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpGuestTab(tester, c.preview);

      expect(find.text(c.sample).hitTestable(), findsNothing);
      expect(find.bySemanticsLabel(RegExp(RegExp.escape(c.sample))), findsNothing);
      expect(find.bySemanticsLabel('Track TV Shows'), findsOneWidget);
      handle.dispose();
    });
  }

  testWidgets('without a preview the poster wall and checklist stay', (tester) async {
    final cubit = AuthCubit(authRepository: MockAuthRepository());
    addTearDown(cubit.close);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<AuthCubit>.value(
          value: cubit,
          child: const Scaffold(
            body: AuthRequiredView(
              title: 'Feedback',
              subtitle: 'Sign in to vote.',
              features: ['Checklist item'],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ImageFiltered), findsNothing);
    expect(find.text('Checklist item'), findsOneWidget);
  });

  test('sample heatmap fills every day of the month with 0-4', () {
    final counts = ProfileGuestPreview.sampleCounts(DateTime(2026, 2));
    expect(counts.length, 28);
    expect(counts.values.every((v) => v >= 0 && v <= 4), isTrue);
    expect(counts.values.toSet().length, greaterThan(3));
  });
}
