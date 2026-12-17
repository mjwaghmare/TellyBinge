import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/constants/app_storage_keys.dart';
import 'package:popverse/core/network/tmdb_client.dart';
import 'package:popverse/core/services/notification_service.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/features/profile/presentation/cubit/settings_cubit.dart';
import 'package:popverse/features/profile/presentation/widgets/notification_alerts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stands in for the phone: [allowed] is its current answer.
class _FakePhone implements NotificationService {
  bool allowed = true;
  bool canOpenSettings = true;
  int asked = 0;
  int opened = 0;
  int reconciled = 0;
  Completer<void>? dialog;

  @override
  Future<bool> requestPermissions() async {
    asked++;
    await dialog?.future;
    return allowed;
  }

  @override
  Future<bool> hasSystemPermission() async => allowed;

  @override
  Future<bool> openSystemSettings() async {
    opened++;
    return canOpenSettings;
  }

  @override
  Future<void> reconcile({bool force = false}) async => reconciled++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late _FakePhone phone;

  setUpAll(() => dotenv.load(mergeWith: {}));

  Future<SettingsCubit> cubitWith({required bool saved}) async {
    SharedPreferences.setMockInitialValues({
      AppStorageKeys.notificationsEnabled: saved,
    });
    prefs = await SharedPreferences.getInstance();
    phone = _FakePhone();
    final cubit = SettingsCubit(
      prefs: prefs,
      tmdbClient: TmdbClient(),
      notificationService: phone,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  bool? saved() => prefs.getBool(AppStorageKeys.notificationsEnabled);

  test('a refusal is reported as blocked, and nothing is saved as on', () async {
    final cubit = await cubitWith(saved: false);
    phone.allowed = false;
    await cubit.toggleNotifications(true);

    expect(cubit.state.notificationsBlocked, isTrue);
    expect(cubit.state.alertsOn, isFalse);
    expect(saved(), isFalse);
  });

  test('alerts blocked later in the phone settings stop showing as on', () async {
    final cubit = await cubitWith(saved: true);
    expect(cubit.state.alertsOn, isTrue);
    phone.allowed = false;
    await cubit.refreshNotificationAccess();

    expect(cubit.state.notificationsBlocked, isTrue);
    expect(cubit.state.alertsOn, isFalse);
    expect(saved(), isTrue, reason: 'their own choice is kept');
  });

  test('allowing them in the phone settings turns alerts on', () async {
    final cubit = await cubitWith(saved: false);
    phone.allowed = false;
    await cubit.toggleNotifications(true);
    phone.allowed = true;
    final before = phone.reconciled;
    await cubit.refreshNotificationAccess();

    expect(cubit.state.alertsOn, isTrue);
    expect(saved(), isTrue);
    expect(phone.reconciled, before + 1, reason: 'alerts are scheduled again');
  });

  test('a permission never asked for is not called blocked', () async {
    final cubit = await cubitWith(saved: false);
    phone.allowed = false;
    await cubit.refreshNotificationAccess();
    expect(cubit.state.notificationsBlocked, isFalse);
  });

  test('permission alone never turns alerts on', () async {
    final cubit = await cubitWith(saved: false);
    await cubit.refreshNotificationAccess();
    expect(cubit.state.alertsOn, isFalse);
  });

  test('a second tap while the dialog is up asks only once', () async {
    final cubit = await cubitWith(saved: false);
    phone.dialog = Completer<void>();
    final first = cubit.toggleNotifications(true);
    await cubit.toggleNotifications(true);
    await cubit.refreshNotificationAccess();
    phone.dialog!.complete();
    await first;

    expect(phone.asked, 1);
    expect(cubit.state.alertsOn, isTrue);
  });

  testWidgets('coming back from the phone settings updates the page', (
    tester,
  ) async {
    final cubit = await cubitWith(saved: true);
    phone.allowed = false;
    await tester.pumpWidget(
      BlocProvider<SettingsCubit>.value(
        value: cubit,
        child: const MaterialApp(
          home: NotificationAccessWatcher(child: SizedBox()),
        ),
      ),
    );
    await tester.pump();
    expect(cubit.state.notificationsBlocked, isTrue);

    phone.allowed = true;
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(cubit.state.alertsOn, isTrue);
  });

  testWidgets('says so when the phone settings cannot be opened', (
    tester,
  ) async {
    final cubit = await cubitWith(saved: false);
    phone.canOpenSettings = false;
    await tester.pumpWidget(
      BlocProvider<SettingsCubit>.value(
        value: cubit,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => openPhoneNotificationSettings(context),
                child: const Text('Go'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Go'));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining("Couldn't open"), findsOneWidget);
  });

  testWidgets('the phone settings still open once the page has closed', (
    tester,
  ) async {
    final cubit = await cubitWith(saved: false);
    late BuildContext page;
    await tester.pumpWidget(
      BlocProvider<SettingsCubit>.value(
        value: cubit,
        child: Builder(
          builder: (context) {
            page = context;
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpWidget(const SizedBox());
    expect(page.mounted, isFalse);

    await openPhoneNotificationSettings(page, settings: cubit);
    expect(phone.opened, 1);
  });

  testWidgets('the banner fits a small screen with the largest text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    var taps = 0;
    for (final blocked in const [true, false]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: ListView(
              children: [
                NotificationAlertsBanner(
                  isBlocked: blocked,
                  onPressed: () => taps++,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(
        find.text(blocked ? 'Open phone settings' : 'Turn on notifications'),
      );
    }
    expect(taps, 2);
    expect(tester.takeException(), isNull);
  });
}
