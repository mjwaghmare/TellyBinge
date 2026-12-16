import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:popverse/core/models/app_version_info.dart';
import 'package:popverse/core/services/app_update_service.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/core/widgets/app_update_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final service = AppUpdateService.instance;

  Future<PackageInfo> installed() async => PackageInfo(
    appName: 'PopVerse',
    packageName: 'com.mwstudio.popverse',
    version: '1.0.0',
    buildNumber: '1',
  );

  Future<BuildContext> pumpHost(WidgetTester tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme(),
        home: Scaffold(
          body: Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    return ctx;
  }

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('a failed read says so and offers Retry, never "up to date"', (tester) async {
    final ctx = await pumpHost(tester);
    final outcome = await service.checkForUpdatesManual(
      ctx,
      packageInfo: installed,
      fetch: () async => const VersionFetchResult.failed(),
    );
    await tester.pump();

    expect(outcome, ManualUpdateCheckOutcome.failed);
    expect(find.textContaining("Couldn't check for updates"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.textContaining('latest version'), findsNothing);
  });

  testWidgets('not configured and current version both say latest version', (tester) async {
    final ctx = await pumpHost(tester);
    final a = await service.checkForUpdatesManual(
      ctx,
      packageInfo: installed,
      fetch: () async => const VersionFetchResult.notConfigured(),
    );
    final b = await service.checkForUpdatesManual(
      ctx,
      packageInfo: installed,
      fetch: () async => const VersionFetchResult.found(
        AppVersionInfo(latestVersion: '1.0.0', isOptional: true),
      ),
    );
    await tester.pump();

    expect(a, ManualUpdateCheckOutcome.upToDate);
    expect(b, ManualUpdateCheckOutcome.upToDate);
    expect(find.text("You're on the latest version (v1.0.0)"), findsWidgets);
  });

  testWidgets('an available update shows the dialog from the fetched info', (tester) async {
    final ctx = await pumpHost(tester);
    final future = service.checkForUpdatesManual(
      ctx,
      packageInfo: installed,
      prefs: await SharedPreferences.getInstance(),
      fetch: () async => const VersionFetchResult.found(
        AppVersionInfo(latestVersion: '1.2.0', isOptional: true),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppUpdateDialog), findsOneWidget);

    Navigator.of(ctx).pop();
    await tester.pumpAndSettle();
    expect(await future, ManualUpdateCheckOutcome.updateShown);
  });

  testWidgets('taps while a check is running are ignored; spinner flag tracks it', (tester) async {
    final ctx = await pumpHost(tester);
    final gate = Completer<VersionFetchResult>();
    final first = service.checkForUpdatesManual(
      ctx,
      packageInfo: installed,
      fetch: () => gate.future,
    );
    await tester.pump();
    expect(service.manualCheckInProgress.value, isTrue);

    final second = await service.checkForUpdatesManual(
      ctx,
      packageInfo: installed,
      fetch: () async => const VersionFetchResult.notConfigured(),
    );
    expect(second, ManualUpdateCheckOutcome.busy);

    gate.complete(const VersionFetchResult.notConfigured());
    expect(await first, ManualUpdateCheckOutcome.upToDate);
    expect(service.manualCheckInProgress.value, isFalse);
    await tester.pump(const Duration(seconds: 5));
  });
}
