import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/features/auth/domain/models/account_deletion.dart';

void main() {
  const steps = 7;

  test('a step still counting does not jump the bar ahead', () {
    const counting = AccountDeletionProgress(AccountDeletionStep.community);
    expect(counting.stepFraction, isNull);
    expect(counting.overallFraction, closeTo(1 / steps, 1e-9));
  });

  test('the bar only moves forward as a step is counted and worked', () {
    final reports = [
      const AccountDeletionProgress(AccountDeletionStep.community),
      const AccountDeletionProgress(AccountDeletionStep.community, total: 4),
      const AccountDeletionProgress(AccountDeletionStep.community, done: 2, total: 4),
      const AccountDeletionProgress(AccountDeletionStep.community, done: 4, total: 4),
      const AccountDeletionProgress(AccountDeletionStep.library),
    ].map((p) => p.overallFraction).toList();

    for (var i = 1; i < reports.length; i++) {
      expect(reports[i], greaterThanOrEqualTo(reports[i - 1]));
    }
  });

  test('an empty step counts as finished', () {
    const empty = AccountDeletionProgress(AccountDeletionStep.lists, total: 0);
    expect(empty.stepFraction, 1);
  });
}
