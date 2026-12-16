import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/features/feedback/domain/models/feedback_item.dart';
import 'package:popverse/features/feedback/domain/repositories/feedback_repository.dart';
import 'package:popverse/features/feedback/presentation/pages/feedback_board_page.dart';

class _FakeUser extends Fake implements User {
  @override
  String get uid => 'user-1';
}

class _FakeAuth extends Fake implements FirebaseAuth {
  final _user = _FakeUser();

  @override
  User? get currentUser => _user;

  @override
  Stream<User?> authStateChanges() => Stream.value(_user);
}

class _FakeRepository extends Fake implements FeedbackRepository {
  // ignore: close_sinks, the test ends with the page still listening
  var controller = StreamController<List<FeedbackItem>>();
  int subscriptions = 0;

  @override
  Stream<List<FeedbackItem>> getFeedbacksStream({
    String? currentUserId,
    int limit = 50,
    FeedbackCategory? category,
  }) {
    subscriptions++;
    controller = StreamController<List<FeedbackItem>>();
    return controller.stream;
  }
}

const _bug = FeedbackItem(
  id: 'feedback-1',
  title: 'Calendar is cut off',
  description: 'Description',
  category: FeedbackCategory.bug,
  status: FeedbackStatus.open,
  votes: 1,
  userId: 'author-1',
  userName: 'Morgan',
  userAvatar: '',
  appVersion: 'v1.0.0',
  upvotedUserIds: ['author-1'],
);

void main() {
  late _FakeRepository repository;

  Future<void> pumpBoard(WidgetTester tester) async {
    repository = _FakeRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: FeedbackBoardPage(
          feedbackRepository: repository,
          auth: _FakeAuth(),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('an empty board has no search or filters', (tester) async {
    await pumpBoard(tester);
    repository.controller.add([]);
    await tester.pumpAndSettle();

    expect(find.text('No feedback yet'), findsOneWidget);
    expect(find.text('Submit feedback'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('All'), findsNothing);
    expect(find.byTooltip('Submit feedback'), findsOneWidget);
  });

  testWidgets('search stays when it is the search that matches nothing', (
    tester,
  ) async {
    await pumpBoard(tester);
    repository.controller.add([_bug]);
    await tester.pumpAndSettle();
    expect(find.text('Calendar is cut off'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No matching feedback'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);

    await tester.tap(find.text('Reset filters'));
    await tester.pumpAndSettle();
    expect(find.text('Calendar is cut off'), findsOneWidget);
  });

  testWidgets('a slow answer is not shown as an empty board', (tester) async {
    await pumpBoard(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('No feedback yet'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pump(const Duration(seconds: 11));
    expect(find.text('Couldn\'t load feedback'), findsOneWidget);

    // A late answer still counts.
    repository.controller.add([_bug]);
    await tester.pumpAndSettle();
    expect(find.text('Calendar is cut off'), findsOneWidget);
  });

  testWidgets('a failed load offers a retry, not "No feedback yet"', (
    tester,
  ) async {
    await pumpBoard(tester);
    repository.controller.addError(Exception('permission-denied'));
    await tester.pumpAndSettle();

    expect(find.text('Couldn\'t load feedback'), findsOneWidget);
    expect(find.text('No feedback yet'), findsNothing);
    expect(find.textContaining('permission-denied'), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(repository.subscriptions, 2);
    repository.controller.add([_bug]);
    await tester.pumpAndSettle();
    expect(find.text('Calendar is cut off'), findsOneWidget);
  });
}
