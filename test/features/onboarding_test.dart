import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:popverse/core/constants/app_constants.dart';
import 'package:popverse/core/constants/app_storage_keys.dart';
import 'package:popverse/core/network/tmdb_client.dart';
import 'package:popverse/core/theme/app_theme.dart';
import 'package:popverse/features/auth/domain/models/account_deletion.dart';
import 'package:popverse/features/auth/domain/models/user_model.dart';
import 'package:popverse/features/auth/domain/repositories/auth_repository.dart';
import 'package:popverse/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:popverse/features/auth/presentation/pages/login_page.dart';
import 'package:popverse/features/onboarding/data/onboarding_storage.dart';
import 'package:popverse/features/onboarding/presentation/pages/onboarding_gate.dart';
import 'package:popverse/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:popverse/features/onboarding/presentation/widgets/onboarding_poster_wall.dart';
import 'package:popverse/features/onboarding/presentation/widgets/onboarding_slides.dart';
import 'package:popverse/features/profile/presentation/cubit/settings_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Stream<UserModel?> get user => const Stream.empty();

  @override
  Future<UserModel?> getCurrentUser() async => null;

  @override
  Future<UserModel?> signInWithGoogle() async => null;

  @override
  Future<void> signOut() async {}

  @override
  Future<void> deleteAccount({AccountDeletionProgressCallback? onProgress}) async {}
}

/// Stands in for the system permission dialog: [allow] is the user's answer.
class _FakeSettingsCubit extends SettingsCubit {
  _FakeSettingsCubit({
    required super.prefs,
    required super.tmdbClient,
    required this.allow,
  });

  final bool allow;
  int asked = 0;
  Completer<void>? dialog;

  @override
  Future<void> toggleNotifications(bool value) async {
    asked++;
    await dialog?.future;
    emit(state.copyWith(notificationsEnabled: allow));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late TmdbClient tmdbClient;
  late _FakeAuthRepository authRepository;

  setUp(() async {
    await dotenv.load(mergeWith: {});
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    tmdbClient = TmdbClient();
    authRepository = _FakeAuthRepository();
  });

  Widget buildTestApp(
    Widget child, {
    SettingsCubit? settings,
    ThemeData? theme,
  }) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<SharedPreferences>.value(value: prefs),
        RepositoryProvider<AuthRepository>.value(value: authRepository),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<SettingsCubit>(
            create: (_) =>
                settings ?? SettingsCubit(prefs: prefs, tmdbClient: tmdbClient),
          ),
          BlocProvider<AuthCubit>(
            create: (_) => AuthCubit(authRepository: authRepository),
          ),
        ],
        child: MaterialApp(
          theme: theme,
          home: child,
        ),
      ),
    );
  }

  testWidgets('OnboardingPage displays 4 slides including genre matching and completes on finish',
      (tester) async {
    bool finished = false;

    await tester.pumpWidget(
      buildTestApp(
        OnboardingPage(
          onFinished: () {
            finished = true;
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Slide 1: Tracking
    expect(find.byType(TrackingSlide), findsOneWidget);
    expect(find.text(AppConstants.onboardingSlide1Badge.toUpperCase()), findsOneWidget);
    expect(find.text(AppConstants.onboardingSlide1Title), findsOneWidget);
    expect(find.text(AppConstants.onboardingNextButton), findsOneWidget);
    expect(find.text(AppConstants.onboardingSkipButton), findsOneWidget);

    // Tap Next -> Slide 2 (Releases)
    await tester.tap(find.text(AppConstants.onboardingNextButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(ReleasesSlide), findsOneWidget);
    expect(find.text(AppConstants.onboardingSlide2Badge.toUpperCase()), findsOneWidget);
    expect(find.text(AppConstants.onboardingSlide2Title), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 300)); // footer slides in

    // This slide asks about notifications instead of offering Next
    expect(find.text(AppConstants.onboardingNextButton), findsNothing);
    expect(find.text(AppConstants.onboardingNotifyButton), findsOneWidget);

    // Tap Not now -> Slide 3 (Surprise Me)
    await tester.tap(find.text(AppConstants.onboardingNotifyLaterButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(DiscoverSlide), findsOneWidget);
    expect(find.text(AppConstants.onboardingSlide3Badge.toUpperCase()), findsOneWidget);
    expect(find.text(AppConstants.onboardingSlide3Title), findsOneWidget);

    // Tap Next -> Slide 4 (MatchingSlide)
    await tester.tap(find.text(AppConstants.onboardingNextButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(MatchingSlide), findsOneWidget);
    expect(find.text(AppConstants.onboardingSlide5Badge.toUpperCase()), findsOneWidget);
    expect(find.text(AppConstants.onboardingSlide5Title), findsOneWidget);
    // Button on slide 4 is 'Start tracking' before any genre is selected
    expect(find.text(AppConstants.onboardingStartButton), findsOneWidget);

    // Selecting a genre switches CTA to 'Build my feed'
    await tester.tap(find.text('Comedy'));
    await tester.pump();
    expect(find.text(AppConstants.onboardingBuildFeedButton), findsOneWidget);

    final skipVisibility = tester.widget<Visibility>(
      find.ancestor(
        of: find.text(AppConstants.onboardingSkipButton),
        matching: find.byType(Visibility),
      ),
    );
    expect(skipVisibility.visible, isFalse);

    // Tap 'Build my feed'
    await tester.tap(find.text(AppConstants.onboardingBuildFeedButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(finished, isTrue);
    expect(OnboardingStorage(prefs).preferredGenres, ['Comedy']);
    expect(prefs.getBool(AppStorageKeys.pendingOnboardingGenresSync), isTrue);
  });

  Future<_FakeSettingsCubit> openReleasesSlide(
    WidgetTester tester, {
    required bool allow,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final settings = _FakeSettingsCubit(
      prefs: prefs,
      tmdbClient: tmdbClient,
      allow: allow,
    );
    await tester.pumpWidget(
      buildTestApp(OnboardingPage(onFinished: () {}), settings: settings),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text(AppConstants.onboardingNextButton));
    await tester.pumpAndSettle();
    return settings;
  }

  testWidgets('allowing notifications confirms it and then offers Next', (tester) async {
    final settings = await openReleasesSlide(tester, allow: true);
    expect(settings.asked, 0, reason: 'only a tap may open the dialog');

    await tester.tap(find.text(AppConstants.onboardingNotifyButton));
    await tester.pumpAndSettle();

    expect(settings.asked, 1);
    expect(find.byType(ReleasesSlide), findsOneWidget);
    expect(find.text(AppConstants.onboardingNotifyOnLabel), findsOneWidget);
    expect(find.text(AppConstants.onboardingNotifyLaterButton), findsNothing);

    await tester.tap(find.text(AppConstants.onboardingNextButton));
    await tester.pumpAndSettle();
    expect(find.byType(DiscoverSlide), findsOneWidget);
    expect(find.text(AppConstants.onboardingNotifyOnLabel), findsNothing);
  });

  testWidgets('refusing notifications moves on to the next slide', (tester) async {
    final settings = await openReleasesSlide(tester, allow: false);
    await tester.tap(find.text(AppConstants.onboardingNotifyButton));
    await tester.pumpAndSettle();
    expect(settings.asked, 1);
    expect(find.byType(DiscoverSlide), findsOneWidget);
  });

  testWidgets('a second tap while the dialog is open does not ask again', (tester) async {
    final settings = await openReleasesSlide(tester, allow: true);
    settings.dialog = Completer<void>();
    await tester.tap(find.text(AppConstants.onboardingNotifyButton));
    await tester.pump();
    await tester.tap(find.text(AppConstants.onboardingNotifyButton));
    await tester.pump();
    expect(settings.asked, 1);
    settings.dialog!.complete();
    await tester.pumpAndSettle();
    expect(find.text(AppConstants.onboardingNotifyOnLabel), findsOneWidget);
  });

  testWidgets('the notification buttons fit with large text', (tester) async {
    await openReleasesSlide(tester, allow: true, textScale: 1.5);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text(AppConstants.onboardingNotifyButton));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Skip saves no genres, so Explore can still ask', (tester) async {
    var finished = false;
    await tester.pumpWidget(
      buildTestApp(OnboardingPage(onFinished: () => finished = true)),
    );
    await tester.pump();
    await tester.tap(find.text(AppConstants.onboardingSkipButton));
    await tester.pumpAndSettle();

    expect(finished, isTrue);
    expect(OnboardingStorage(prefs).preferredGenres, isEmpty);
    expect(prefs.getBool(AppStorageKeys.pendingOnboardingGenresSync), isNull);
  });

  testWidgets('screen readers hear which page they are on', (tester) async {
    final handle = tester.ensureSemantics();
    await openReleasesSlide(tester, allow: true);
    expect(find.bySemanticsLabel('Page 2 of 4'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('no poster appears twice on the wall', (tester) async {
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    for (final size in const [Size(1080, 1920), Size(1080, 2340), Size(1080, 2640)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        MaterialApp(
          home: OnboardingPosterWall(key: ValueKey(size)),
        ),
      );
      final shown = tester
          .widgetList<Image>(find.byType(Image))
          .map((i) => ((i.image as ResizeImage).imageProvider as AssetImage).assetName)
          .toList();
      expect(shown, isNotEmpty);
      expect(shown.toSet().length, shown.length, reason: '$size');
    }
  });

  testWidgets('headlines stay light when the app is in light mode', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    double brightness(String text) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
      return paragraph.text.style!.color!.computeLuminance();
    }

    await tester.pumpWidget(
      buildTestApp(const OnboardingGate(), theme: AppTheme.lightTheme()),
    );
    await tester.pump();
    expect(brightness(AppConstants.onboardingSlide1Title), greaterThan(0.7));

    await tester.tap(find.text(AppConstants.onboardingSkipButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(brightness('Everything you watch, in one place.'), greaterThan(0.7));
  });

  testWidgets('OnboardingGate displays OnboardingPage and completes to LoginPage',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      buildTestApp(const OnboardingGate()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Initially shows OnboardingPage
    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);

    // Tap Skip on intro carousel
    await tester.tap(find.text(AppConstants.onboardingSkipButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Now completes directly to LoginPage
    expect(find.byType(LoginPage), findsOneWidget);
  });
}
