import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/features/auth/domain/models/account_deletion.dart';
import 'package:popverse/features/profile/presentation/widgets/delete_account_sheet.dart';

void main() {
  late Completer<void> deletion;
  late AccountDeletionProgressCallback report;
  int calls = 0;
  bool? result;

  // Made inside each test: a Completer created in setUp lives outside the
  // test's fake-async zone and never resumes the sheet.
  Future<void> openSheet(WidgetTester tester) async {
    deletion = Completer<void>();
    calls = 0;
    result = null;
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showModalBottomSheet<bool>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => DeleteAccountSheet(
                    doneHold: const Duration(milliseconds: 500),
                    onDelete: (onProgress) {
                      calls++;
                      report = onProgress;
                      return deletion.future;
                    },
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Finder deleteButton() => find.widgetWithText(ElevatedButton, 'Delete account');

  Future<void> confirm(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), 'delete');
    await tester.pump();
    await tester.tap(deleteButton());
    await tester.pump();
  }

  testWidgets('lists what is erased and needs DELETE typed first', (tester) async {
    await openSheet(tester);

    expect(find.text('Watch history & progress'), findsOneWidget);
    expect(find.text('Feedback posts, comments & votes'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(deleteButton()).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'DELET');
    await tester.pump();
    expect(tester.widget<ElevatedButton>(deleteButton()).onPressed, isNull);

    await tester.showKeyboard(find.byType(TextField));
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.enterText(find.byType(TextField), ' delete ');
    await tester.pump();
    expect(tester.widget<ElevatedButton>(deleteButton()).onPressed, isNotNull);
    // The keyboard closes once the word is complete.
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('shows each step live, then the deleted state, then closes', (tester) async {
    await openSheet(tester);
    await confirm(tester);
    expect(calls, 1);
    expect(find.text('Deleting your account…'), findsOneWidget);

    report(const AccountDeletionProgress(AccountDeletionStep.library, done: 3, total: 10));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('3 / 10'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Feedback posts, comments & votes, done'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Shows, movies & watchlist, in progress'), findsOneWidget);
    expect(find.bySemanticsLabel('Watch history, waiting'), findsOneWidget);

    // The back gesture can't close it mid-deletion.
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Deleting your account…'), findsOneWidget);

    report(const AccountDeletionProgress(AccountDeletionStep.library, done: 10, total: 10));
    deletion.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Account deleted'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    // No button: it closes on its own.
    expect(find.text('Done'), findsNothing);

    await tester.pumpAndSettle();
    expect(find.byType(DeleteAccountSheet), findsNothing);
    expect(result, isTrue);
  });

  testWidgets('backing out of the Google check returns to the form', (tester) async {
    await openSheet(tester);
    await confirm(tester);

    deletion.completeError(const AccountDeletionCancelled());
    await tester.pumpAndSettle();

    expect(find.text('Deletion cancelled. Nothing was deleted.'), findsOneWidget);
    expect(deleteButton(), findsOneWidget);
  });

  testWidgets('a failure explains what happened and can be retried', (tester) async {
    await openSheet(tester);
    await confirm(tester);

    report(const AccountDeletionProgress(AccountDeletionStep.history, done: 0, total: 4));
    deletion.completeError(
      const AccountDeletionFailed(
        reason: AccountDeletionFailure.network,
        dataRemoved: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Deletion stopped'), findsOneWidget);
    expect(find.textContaining('Check your connection'), findsOneWidget);
    expect(find.textContaining('account is still active'), findsOneWidget);
    expect(find.bySemanticsLabel('Watch history, stopped'), findsOneWidget);

    deletion = Completer<void>();
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(calls, 2);
    expect(find.text('Deleting your account…'), findsOneWidget);
  });
}
