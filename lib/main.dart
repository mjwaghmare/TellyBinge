import 'dart:async';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'app/shell_navigation_page.dart';
import 'core/constants/app_assets.dart';
import 'core/constants/app_constants.dart';
import 'core/constants/app_storage_keys.dart';
import 'core/network/app_http_overrides.dart';
import 'core/network/tmdb_client.dart';
import 'core/services/analytics_service.dart';
import 'core/services/app_haptics.dart';
import 'core/services/app_update_service.dart';
import 'core/services/watch_region.dart';
import 'core/services/widget_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/background_sync_service.dart';
import 'core/services/quick_actions_service.dart';
import 'core/widgets/app_snackbar.dart';
import 'core/widgets/page_not_found.dart';
import 'features/show_details/presentation/pages/show_details_page.dart';
import 'features/explore/presentation/pages/movie_details_page.dart';
import 'core/storage/settings_storage.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/cubit/theme_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'features/profile/presentation/cubit/settings_cubit.dart';
import 'features/profile/presentation/widgets/notification_alerts.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/cubit/auth_state.dart';
import 'features/onboarding/presentation/pages/onboarding_gate.dart';
import 'features/search/presentation/cubit/explore_feed_cubit.dart';
import 'features/search/presentation/cubit/tv_status_cubit.dart';
import 'features/movies/presentation/cubit/movie_watchlist_cubit.dart';
import 'features/movies/domain/repositories/movie_watchlist_repository.dart';
import 'features/movies/data/repositories/movie_watchlist_repository_impl.dart';
import 'features/dashboard/presentation/cubit/tv_show_watchlist_cubit.dart';
import 'features/dashboard/domain/repositories/tv_watchlist_repository.dart';
import 'features/dashboard/data/repositories/tv_watchlist_repository_impl.dart';
import 'features/custom_lists/domain/repositories/custom_lists_repository.dart';
import 'features/custom_lists/data/repositories/custom_lists_repository_impl.dart';
import 'features/custom_lists/presentation/cubit/custom_lists_cubit.dart';
import 'core/sync/sync_status_cubit.dart';
import 'features/profile/presentation/cubit/achievements_cubit.dart';
import 'features/profile/domain/repositories/achievements_repository.dart';
import 'features/profile/data/repositories/achievements_repository_impl.dart';
import 'firebase_options.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Portrait only; matches the orientations declared in Info.plist and
  // AndroidManifest.xml.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Install in-app DoH HTTP overrides to bypass ISP-level DNS blocking
  HttpOverrides.global = AppHttpOverrides();

  // Global uncaught error handling for production stability
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('Global Flutter Error: ${details.exceptionAsString()}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Global Platform Error: $error\n$stack');
    return true;
  };

  // The splash covers the service start-up below, which takes far longer than
  // decoding its two pictures. Loading them first keeps the logo from blinking
  // as the native launch screen goes away.
  await _SplashScreen.loadImages();
  runApp(
    const Directionality(
      textDirection: TextDirection.ltr,
      child: _SplashScreen(),
    ),
  );

  // Initialize Firebase first — the WidgetService background interactivity callback
  // fires in a headless isolate that requires Firebase to already be ready.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('Global Flutter Error: ${details.exceptionAsString()}');
    if (!kDebugMode) {
      unawaited(FirebaseCrashlytics.instance.recordFlutterFatalError(details));
    }
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Global Platform Error: $error\n$stack');
    if (!kDebugMode) {
      unawaited(
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true),
      );
    }
    return true;
  };

  // Run independent startup initializers concurrently to reduce cold-start time.
  // Non-critical initializers are bounded by a timeout so a slow or hanging
  // platform channel cannot stall _SplashScreen indefinitely.
  const startupTimeout = Duration(seconds: 5);
  Future<void> runOptional(String name, Future<void> Function() task) async {
    try {
      final future = task();
      future.ignore(); // Prevent late errors after timeout from becoming fatal.
      await future.timeout(startupTimeout);
    } on TimeoutException {
      debugPrint('Warning: $name timed out after ${startupTimeout.inSeconds}s');
    } catch (e) {
      debugPrint('Warning: Could not initialize $name: $e');
    }
  }

  final settingsStorage = SettingsStorage();
  Map<String, dynamic> settings = const {};
  late final SharedPreferences prefs;

  await Future.wait([
    runOptional(
      'Crashlytics',
      () => FirebaseCrashlytics.instance
          .setCrashlyticsCollectionEnabled(!kDebugMode),
    ),
    runOptional('WidgetService', WidgetService.initialize),
    runOptional('NotificationService', () => NotificationService().initialize()),
    runOptional('WatchRegion', WatchRegion.initialize),
    runOptional('Google Sign-In', () async {
      final serverClientId = AppConstants.googleServerClientId;
      await GoogleSignIn.instance.initialize(
        serverClientId: serverClientId.isNotEmpty ? serverClientId : null,
      );
    }),
    runOptional('.env file', () => dotenv.load(fileName: '.env')),
    () async {
      try {
        final future = settingsStorage.readSettings();
        future.ignore();
        settings = await future.timeout(
          startupTimeout,
          onTimeout: () {
            debugPrint(
              'Warning: SettingsStorage timed out after '
              '${startupTimeout.inSeconds}s',
            );
            return const {};
          },
        );
      } catch (e) {
        debugPrint('Warning: Could not initialize SettingsStorage: $e');
      }
    }(),
    // Required synchronously by MyApp / OnboardingGate.
    SharedPreferences.getInstance().then((value) => prefs = value),
  ]);

  final themeModeStr = settings['theme_mode'] as String?;
  final ThemeMode initialThemeMode;
  if (themeModeStr == 'system') {
    initialThemeMode = ThemeMode.system;
  } else if (themeModeStr == 'light') {
    initialThemeMode = ThemeMode.light;
  } else if (themeModeStr == 'dark') {
    initialThemeMode = ThemeMode.dark;
  } else {
    final isDarkLegacy = settings['dark_mode'] as bool?;
    initialThemeMode = isDarkLegacy == null
        ? ThemeMode.system
        : (isDarkLegacy ? ThemeMode.dark : ThemeMode.light);
  }

  AppHaptics.isEnabled = prefs.getBool(AppStorageKeys.hapticsEnabled) ?? true;

  runApp(
    MyApp(
      settingsStorage: settingsStorage,
      initialThemeMode: initialThemeMode,
      prefs: prefs,
    ),
  );

  // Defer periodic background sync setup until after the app starts rendering.
  unawaited(
    BackgroundSyncService()
        .initialize()
        .then((_) => BackgroundSyncService().registerPeriodicSync())
        .catchError(
          (Object e) => debugPrint(
            'Warning: Could not initialize background sync: $e',
          ),
        ),
  );
}

class MyApp extends StatefulWidget {
  final SettingsStorage settingsStorage;
  final ThemeMode initialThemeMode;
  final SharedPreferences prefs;

  const MyApp({
    super.key,
    required this.settingsStorage,
    required this.initialThemeMode,
    required this.prefs,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  StreamSubscription<Uri?>? _widgetClickSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HomeWidget.setAppGroupId(WidgetService.iOSGroupId);
    QuickActionsService.instance.initialize(navigatorKey);

    // Handle cold launch: app was opened by tapping a widget Link while terminated.
    HomeWidget.initiallyLaunchedFromHomeWidget().then((uri) {
      if (uri != null) _handleWidgetUri(uri);
    });

    // Handle warm launch: app is already running, user taps a widget row.
    // Also reset the AuthGate sync throttle so re-entering the app after a
    // background mark-as-watched always triggers a fresh widget data pull.
    _widgetClickSubscription = HomeWidget.widgetClicked.listen((uri) {
      _AuthGateState.invalidateSyncThrottle();
      if (uri != null) _handleWidgetUri(uri);
    });

    // Notification taps carry the same popverse:// deep links the widget uses,
    // so they route through the same handler. Assigned here rather than at
    // NotificationService.initialize() time, which runs before any navigator
    // exists.
    NotificationService().onNotificationTap = (payload) {
      final uri = Uri.tryParse(payload);
      if (uri != null) {
        unawaited(
          AnalyticsService.instance.logNotificationOpened(
            targetType: uri.host.isEmpty ? 'root' : uri.host,
          ),
        );
        _handleWidgetUri(uri, fromNotification: true);
      }
    };

    // Cold launch from a notification: no live callback fired, so the launch
    // details have to be read back explicitly.
    NotificationService().takeLaunchPayload().then((payload) {
      if (payload == null) return;
      final uri = Uri.tryParse(payload);
      if (uri != null) {
        unawaited(
          AnalyticsService.instance.logNotificationOpened(
            targetType: uri.host.isEmpty ? 'root' : uri.host,
          ),
        );
        _handleWidgetUri(uri, fromNotification: true);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _widgetClickSubscription?.cancel();
    super.dispose();
  }

  /// Re-pull widget data when the app returns to the foreground. A widget
  /// mark-as-watched runs in a headless isolate, so the in-app view can be
  /// stale by the time the user opens the app — and no AuthCubit state change
  /// fires on resume to trigger AuthGate's sync.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    super.didChangeAppLifecycleState(state);

    // Leaving the foreground: push out any debounced widget write before iOS
    // suspends the isolate, otherwise marking an episode and immediately
    // swiping to the home screen leaves the widget stale until the next resume.
    // No-op when nothing is queued.
    if (state != AppLifecycleState.resumed) {
      unawaited(WidgetService.flushPendingUpdate());
      final shouldFlushPendingWatchlist = state == AppLifecycleState.paused ||
          state == AppLifecycleState.hidden ||
          state == AppLifecycleState.detached;
      if (shouldFlushPendingWatchlist) {
        final navContext = navigatorKey.currentContext;
        if (navContext != null && navContext.mounted) {
          try {
            await Future.wait([
              navContext.read<MovieWatchlistCubit>().flushPendingMovieRemovals(),
              navContext.read<TvShowWatchlistCubit>().flushPendingStopWatching(),
            ]);
          } catch (_) {}
        }
      }
      return;
    }

    unawaited(NotificationService().promoteFiredNotifications());

    final navContext = navigatorKey.currentContext;
    if (navContext != null && navContext.mounted) {
      unawaited(
        AppUpdateService.instance.checkAndShowUpdate(
          navContext,
          isResume: true,
        ),
      );
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    unawaited(_AuthGateState.syncWidget(uid, force: true));
  }

  @override
  Future<bool> didPushRouteInformation(
    RouteInformation routeInformation,
  ) async {
    final uri = routeInformation.uri;
    final location = uri.toString();
    if (location.startsWith('popverse://')) {
      // Android ACTION_VIEW intents are ignored by home_widget (which only
      // handles HOME_WIDGET_LAUNCH_ACTION), so route them here.
      _handleWidgetUri(uri);
      return true;
    }
    if (location == '/' || location == '') {
      return true; // Intercepted: prevents Flutter Engine from pushing duplicate routes
    }
    return super.didPushRouteInformation(routeInformation);
  }

  /// Routes incoming widget URLs to the correct page.
  /// Currently handles: popverse://show/{showId} and popverse://movie/{movieId}
  void _handleWidgetUri(Uri uri, {bool fromNotification = false}) {
    if (uri.scheme != 'popverse') return;
    if (FirebaseAuth.instance.currentUser == null) return;
    if (!fromNotification) {
      unawaited(
        AnalyticsService.instance.logDeepLinkOpened(
          targetType: uri.host.isEmpty ? 'root' : uri.host,
        ),
      );
    }
    if (uri.host == 'mark_watched') {
      unawaited(
        interactiveWidgetCallback(uri).then(
          (_) => AnalyticsService.instance.logWidgetActionCompleted(
            action: 'mark_watched',
          ),
        ),
      );
      return;
    }
    if (uri.host == 'show') {
      final showIdStr = uri.pathSegments.firstOrNull;
      final showId = int.tryParse(showIdStr ?? '');
      if (showId != null && showId > 0) {
        // Use a post-frame callback so we don't navigate before the widget tree is ready.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final nav = navigatorKey.currentState;
          if (nav == null) return;

          bool alreadyOnShow = false;
          nav.popUntil((route) {
            if (route.settings.name == '/show/$showId') {
              alreadyOnShow = true;
              return true; // Stay on existing show details page
            }
            return route.isFirst; // Pop sub-routes down to root
          });

          if (!alreadyOnShow) {
            nav.push(
              MaterialPageRoute(
                settings: RouteSettings(name: '/show/$showId'),
                builder: (context) => ShowDetailsPage(
                  mediaId: showId,
                  mediaType: 'tv',
                  title: 'Show Details',
                  initialTabIndex: 1,
                ),
              ),
            );
          }
        });
      }
    }
    if (uri.host == 'movie') {
      // Only reachable from a movie release notification — the widget never
      // emits this host.
      final movieId = int.tryParse(uri.pathSegments.firstOrNull ?? '');
      if (movieId != null && movieId > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final nav = navigatorKey.currentState;
          if (nav == null) return;

          bool alreadyOnMovie = false;
          nav.popUntil((route) {
            if (route.settings.name == '/movie/$movieId') {
              alreadyOnMovie = true;
              return true;
            }
            return route.isFirst;
          });

          if (!alreadyOnMovie) {
            nav.push(
              MaterialPageRoute(
                settings: RouteSettings(name: '/movie/$movieId'),
                builder: (context) => MovieDetailsPage(movieId: movieId),
              ),
            );
          }
        });
      }
    }
    // popverse:// (root) — just open the app, no navigation needed.
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<SharedPreferences>.value(value: widget.prefs),
        RepositoryProvider<SettingsStorage>.value(
          value: widget.settingsStorage,
        ),
        RepositoryProvider<AuthRepository>(
          create: (context) => AuthRepositoryImpl(prefs: widget.prefs),
        ),
        RepositoryProvider<TmdbClient>(create: (context) => TmdbClient()),
        RepositoryProvider<MovieWatchlistRepository>(
          create: (context) => MovieWatchlistRepositoryImpl(),
        ),
        RepositoryProvider<TvWatchlistRepository>(
          create: (context) => TvWatchlistRepositoryImpl(),
        ),
        RepositoryProvider<CustomListsRepository>(
          create: (context) => CustomListsRepositoryImpl(),
        ),
        RepositoryProvider<AchievementsRepository>(
          create: (context) => AchievementsRepositoryImpl(),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<SettingsCubit>(
            create: (context) => SettingsCubit(
              prefs: context.read<SharedPreferences>(),
            ),
          ),
          BlocProvider<ThemeCubit>(
            create: (context) => ThemeCubit(
              storage: context.read<SettingsStorage>(),
              initialThemeMode: widget.initialThemeMode,
            ),
          ),
          BlocProvider<AuthCubit>(
            create: (context) => AuthCubit(
              authRepository: context.read<AuthRepository>(),
              prefs: context.read<SharedPreferences>(),
            ),
          ),
          BlocProvider<ExploreFeedCubit>(
            create: (context) =>
                ExploreFeedCubit(tmdbClient: context.read<TmdbClient>()),
          ),
          BlocProvider<TvStatusCubit>(
            create: (context) =>
                TvStatusCubit(tmdbClient: context.read<TmdbClient>()),
          ),
          BlocProvider<MovieWatchlistCubit>(
            create: (context) => MovieWatchlistCubit(
              movieWatchlistRepository: context
                  .read<MovieWatchlistRepository>(),
              tmdbClient: context.read<TmdbClient>(),
            ),
          ),
          BlocProvider<TvShowWatchlistCubit>(
            create: (context) => TvShowWatchlistCubit(
              tvWatchlistRepository: context.read<TvWatchlistRepository>(),
              tmdbClient: context.read<TmdbClient>(),
            ),
          ),
          BlocProvider<AchievementsCubit>(
            create: (context) => AchievementsCubit(
              achievementsRepository: context.read<AchievementsRepository>(),
              prefs: context.read<SharedPreferences>(),
              navigatorKey: navigatorKey,
            ),
          ),
          BlocProvider<CustomListsCubit>(
            create: (context) => CustomListsCubit(
              customListsRepository: context.read<CustomListsRepository>(),
            ),
          ),
          BlocProvider<SyncStatusCubit>(
            create: (context) => SyncStatusCubit(
              movieWatchlistRepository:
                  context.read<MovieWatchlistRepository>(),
              tvWatchlistRepository: context.read<TvWatchlistRepository>(),
              customListsRepository: context.read<CustomListsRepository>(),
            ),
          ),
        ],
        child: BlocBuilder<ThemeCubit, ThemeState>(
          builder: (context, themeState) {
            return MaterialApp(
              title: AppConstants.appName,
              themeMode: themeState.themeMode,
              darkTheme: AppTheme.darkTheme(),
              theme: AppTheme.lightTheme(),
              navigatorKey: navigatorKey,
              scaffoldMessengerKey: scaffoldMessengerKey,
              debugShowCheckedModeBanner: false,
              builder: (context, child) {
                return BlocBuilder<SettingsCubit, SettingsState>(
                  buildWhen: (previous, current) =>
                      previous.reducedMotion != current.reducedMotion,
                  builder: (context, settingsState) {
                    final mediaQuery = MediaQuery.of(context);
                    // Honor the system font size (WCAG 1.4.4). No shrinking on
                    // compact phones; 2.0x is the ceiling Android 14+ offers.
                    final effectiveTextScaler = mediaQuery.textScaler.clamp(
                      maxScaleFactor: 2.0,
                    );
                    return MediaQuery(
                      data: mediaQuery.copyWith(
                        disableAnimations: mediaQuery.disableAnimations ||
                            settingsState.reducedMotion,
                        textScaler: effectiveTextScaler,
                      ),
                      child: child ?? const SizedBox.shrink(),
                    );
                  },
                );
              },
              home: const NotificationAccessWatcher(child: AuthGate()),
              onGenerateRoute: (settings) {
                final path = settings.name;
                if (path != null && path.length > 1) {
                  final uri = Uri.tryParse(path);
                  final segments = uri?.pathSegments ??
                      path
                          .split('/')
                          .where((s) => s.isNotEmpty)
                          .toList();
                  if (segments.isNotEmpty) {
                    final isMovie = segments.contains('movie');
                    final idStr = segments.lastOrNull ?? '';
                    final id = int.tryParse(idStr);
                    if (id != null && id > 0) {
                      if (isMovie) {
                        return MaterialPageRoute(
                          settings: settings,
                          builder: (context) => MovieDetailsPage(movieId: id),
                        );
                      }
                      return MaterialPageRoute(
                        settings: settings,
                        builder: (context) => ShowDetailsPage(
                          mediaId: id,
                          mediaType: 'tv',
                          title: 'Show Details',
                          initialTabIndex: 1,
                        ),
                      );
                    }
                  }
                }
                return null;
              },
              onUnknownRoute: (settings) {
                return MaterialPageRoute(
                  settings: settings,
                  builder: (_) => const PageNotFound(),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  void initState() {
    super.initState();
    final hasUser = FirebaseAuth.instance.currentUser != null;
    unawaited(QuickActionsService.instance.syncShortcuts(
      isAuthenticated: hasUser,
    ));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        AppUpdateService.instance.checkAndShowUpdate(context);
      }
    });
  }

  // Time-based throttle: prevent hammering Firestore on rapid AuthCubit emissions.
  // Static so _MyAppState can reset it from outside the widget tree when a
  // widget click is received (signals the user returned after a background
  // mark-as-watched, meaning we must force a fresh sync regardless of elapsed time).
  static DateTime? _lastSyncTime;
  static const _syncThrottle = Duration(seconds: 30);

  /// Called by _MyAppState when HomeWidget.widgetClicked fires, ensuring the
  /// very next syncWidget call bypasses the throttle.
  static void invalidateSyncThrottle() => _lastSyncTime = null;

  /// [force] skips the throttle — used on app resume and after a widget click,
  /// where the in-app data is known to be potentially stale.
  static Future<void> syncWidget(String uid, {bool force = false}) async {
    final now = DateTime.now();
    if (!force &&
        _lastSyncTime != null &&
        now.difference(_lastSyncTime!) < _syncThrottle) {
      return;
    }
    _lastSyncTime = now;
    try {
      await HomeWidget.saveWidgetData<String>('current_uid', uid);
      await WidgetService.syncWatchlistToWidget(uid);
    } catch (e) {
      debugPrint('AuthGate: Failed to sync widget data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (previous, current) => true,
      listener: (context, state) {
        final isAuthenticated = state is Authenticated;
        unawaited(QuickActionsService.instance.syncShortcuts(
          isAuthenticated: isAuthenticated,
        ));
        if (state is Authenticated) {
          syncWidget(state.user.uid);
          if (defaultTargetPlatform == TargetPlatform.iOS) {
            if (state.user.isAdmin) {
              unawaited(
                NotificationService().scheduleReinstallReminderIfNeeded(
                  isAdmin: true,
                ),
              );
            } else {
              unawaited(NotificationService().cancelReinstallReminders());
            }
          }
          if (state.user.preferredGenres.isNotEmpty) {
            unawaited(context.read<SettingsCubit>().setPreferredGenres(
              state.user.preferredGenres,
              syncToFirestore: false,
            ));
          }
        } else if (state is Unauthenticated || state is AuthGuest) {
          if (defaultTargetPlatform == TargetPlatform.iOS) {
            unawaited(NotificationService().cancelReinstallReminders());
          }
          // A shortcut tapped on a cold launch waits for sign-in to resolve.
          if (state is Unauthenticated) {
            QuickActionsService.instance.consumePendingAction();
          }
          context.read<MovieWatchlistCubit>().clearWatchlist();
          context.read<TvShowWatchlistCubit>().clearWatchlist();
          context.read<CustomListsCubit>().clearLists();
        } else if (state is AuthError && !state.isGuest) {
          AppSnackbar.showError(context, state.message);
        }
      },
      builder: (context, state) {
        if (state is Authenticated) {
          return const ShellNavigationPage(initialIndex: 0);
        } else if (state is AuthGuest ||
            (state is AuthLoginLoading && state.isGuest) ||
            (state is AuthError && state.isGuest)) {
          return const ShellNavigationPage(initialIndex: 2);
        } else if (state is Unauthenticated || state is AuthLoginLoading) {
          return const OnboardingGate();
        } else if (state is AuthError) {
          // If the user still has an active session, retain the shell rather than evicting
          if (FirebaseAuth.instance.currentUser != null) {
            return const ShellNavigationPage(initialIndex: 0);
          }
          return const OnboardingGate();
        } else {
          // Loading states: keep showing the splash screen UI seamlessly
          return const _SplashScreen();
        }
      },
    );
  }
}

/// Shown while sign-in resolves: a screen full of the onboarding posters, dimmed,
/// with the logo on top.
///
/// Before Android 12 the native launch screen shows the same thing as one
/// picture, assets/images/splash_background.png (see flutter_native_splash.yaml),
/// so the two read as one. Change them together. From Android 12 the native
/// screen can only show the logo, on the background colour.
class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  static const ImageProvider _logo = AssetImage(AppAssets.splashLogo);
  static const ImageProvider _wall = AssetImage(AppAssets.splashWall);

  /// Puts the logo and the posters in the image cache.
  static Future<void> loadImages() => Future.wait([_load(_logo), _load(_wall)]);

  /// Completes on failure too: a missing picture must not stop the app from
  /// starting.
  static Future<void> _load(ImageProvider image) {
    final done = Completer<void>();
    final stream = image.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    void finish() {
      if (!done.isCompleted) done.complete();
      stream.removeListener(listener);
    }

    listener = ImageStreamListener(
      (info, _) {
        info.dispose();
        finish();
      },
      onError: (_, _) => finish(),
    );
    stream.addListener(listener);
    return done.future;
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.darkBackground,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Builder(
          builder: (context) {
            // The wall is three columns of 2:3 posters with two 8px gaps. The
            // logo file has clear space around it, so at a poster's height the
            // visible logo is as wide as a poster.
            final logoSize = (MediaQuery.sizeOf(context).width - 16) / 2;
            return Stack(
              fit: StackFit.expand,
              children: [
                const Image(
                  image: _wall,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  excludeFromSemantics: true,
                ),
                ColoredBox(
                  color: AppColors.background.withValues(alpha: 0.6),
                ),
                Center(
                  child: Image(image: _logo, width: logoSize, height: logoSize),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class BouncingScrollBehavior extends ScrollBehavior {
  const BouncingScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics();
  }
}
