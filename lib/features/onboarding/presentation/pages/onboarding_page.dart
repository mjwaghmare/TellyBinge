import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../profile/presentation/cubit/settings_cubit.dart';
import '../widgets/genre_poster_collage.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/widgets/poster_wall.dart';
import '../widgets/onboarding_slides.dart';
import '../../../../core/theme/app_radius.dart';

/// Four-slide intro carousel shown once per install ahead of the login screen.
/// Slide 4 includes the interactive 12-poster genre matching experience.
/// Calls [onFinished] when the user completes the flow or skips.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.onFinished});

  final VoidCallback onFinished;

  /// Fade over the poster wall.
  static final LinearGradient scrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      AppColors.background.withValues(alpha: 0.35),
      AppColors.background.withValues(alpha: 0.75),
      AppColors.background,
      AppColors.background,
    ],
    stops: const [0.0, 0.34, 0.58, 1.0],
  );

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _controller = PageController();
  int _index = 0;

  final Set<int> _selectedPosterIndices = {};
  final Set<String> _selectedGenres = {};

  static const int _totalSlideCount = 4;
  static const int _releasesSlideIndex = 1;
  bool get _isLastSlide => _index == _totalSlideCount - 1;

  /// True while the system permission dialog is up, so a second tap can't
  /// open it again.
  bool _isAskingToNotify = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _togglePoster(int index) {
    setState(() {
      togglePosterSelection(
        index: index,
        selectedIndices: _selectedPosterIndices,
        selectedGenres: _selectedGenres,
      );
    });
  }

  Future<void> _next() async {
    unawaited(AppHaptics.selectionClick());
    if (_isLastSlide) {
      await _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  /// Opens the system permission dialog and saves the choice. If allowed, the
  /// slide stays to confirm it; if not, the flow moves on.
  Future<void> _turnOnNotifications() async {
    if (_isAskingToNotify) return;
    setState(() => _isAskingToNotify = true);
    unawaited(AppHaptics.selectionClick());
    final settings = context.read<SettingsCubit>();
    try {
      await settings.toggleNotifications(true);
    } catch (e) {
      debugPrint('Onboarding: could not turn on notifications: $e');
    }
    if (!mounted) return;
    setState(() => _isAskingToNotify = false);
    if (!settings.state.alertsOn && _index == _releasesSlideIndex) {
      await _next();
    }
  }

  Future<void> _skip() async {
    unawaited(AppHaptics.lightImpact());
    await _finish();
  }

  Future<void> _finish() async {
    if (mounted) {
      await saveOnboardingGenres(
        context: context,
        selectedGenres: _selectedGenres,
      );
    }
    if (mounted) {
      widget.onFinished();
    }
  }

  @override
  Widget build(BuildContext context) {
    final notificationsOn = context.select<SettingsCubit, bool>(
      (cubit) => cubit.state.alertsOn,
    );
    final isReleasesSlide = _index == _releasesSlideIndex;
    final askToNotify = isReleasesSlide && !notificationsOn;

    final slides = [
      const TrackingSlide(),
      const ReleasesSlide(),
      const DiscoverSlide(),
      MatchingSlide(
        selectedIndices: _selectedPosterIndices,
        onToggle: _togglePoster,
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const PosterWall(AppAssets.onboardingWall),
            DecoratedBox(decoration: BoxDecoration(gradient: OnboardingPage.scrim)),
            // The genre slide's text starts high up, where the fade is thin.
            AnimatedOpacity(
              opacity: _isLastSlide ? 0.6 : 0.0,
              duration: const Duration(milliseconds: 250),
              child: const ColoredBox(color: AppColors.background),
            ),
            SafeArea(
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: Visibility(
                        visible: !_isLastSlide,
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        child: TextButton(
                          onPressed: _skip,
                          style: TextButton.styleFrom(
                            // Sits on bare posters, so it needs its own
                            // backing. The touch area is still 48 tall.
                            minimumSize: const Size(AppSpacing.huge, 36.0),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                            tapTargetSize: MaterialTapTargetSize.padded,
                            visualDensity: VisualDensity.standard,
                            backgroundColor: AppColors.background.withValues(
                              alpha: 0.7,
                            ),
                            foregroundColor: AppColors.textPrimary,
                            shape: const StadiumBorder(),
                          ),
                          child: Text(
                            AppConstants.onboardingSkipButton,
                            style: AppTextStyles.xsMedium.withColor(
                              AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: PageView(
                      controller: _controller,
                      onPageChanged: (index) => setState(() => _index = index),
                      children: slides,
                    ),
                  ),
                  AppSpacing.gapH16,
                  _PageDots(count: _totalSlideCount, activeIndex: _index),
                  // Above the button, so the button never moves between slides.
                  AnimatedSize(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    alignment: Alignment.bottomCenter,
                    child: isReleasesSlide
                        ? Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.xs,
                            ),
                            child: _NotifyLine(
                              isOn: notificationsOn,
                              onNotNow: _isAskingToNotify ? null : _next,
                            ),
                          )
                        : const SizedBox(
                            width: double.infinity,
                            height: AppSpacing.md,
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      0,
                      AppSpacing.xl,
                      0,
                    ),
                    child: ElevatedButton(
                      onPressed: askToNotify ? _turnOnNotifications : _next,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.darkBackground,
                        minimumSize: const Size.fromHeight(56.0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        askToNotify
                            ? AppConstants.onboardingNotifyButton
                            : _isLastSlide
                            ? (_selectedGenres.isNotEmpty
                                ? AppConstants.onboardingBuildFeedButton
                                : AppConstants.onboardingStartButton)
                            : AppConstants.onboardingNextButton,
                        style: AppTextStyles.smBold.withColor(
                          AppColors.darkBackground,
                        ),
                      ),
                    ),
                  ),
                  AppSpacing.gapH16,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Line above the main button on the Releases slide: a way past the question,
/// or confirmation once notifications are on.
class _NotifyLine extends StatelessWidget {
  const _NotifyLine({required this.isOn, required this.onNotNow});

  final bool isOn;
  final VoidCallback? onNotNow;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.xsMedium.withColor(AppColors.textSecondary);
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppSpacing.xxxl,
        minWidth: double.infinity,
      ),
      child: Center(
        heightFactor: 1,
        child: isOn
            ? Semantics(
                liveRegion: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_rounded,
                      size: AppSpacing.md,
                      color: AppColors.primary,
                    ),
                    AppSpacing.gapW8,
                    Flexible(
                      child: Text(
                        AppConstants.onboardingNotifyOnLabel,
                        style: style,
                      ),
                    ),
                  ],
                ),
              )
            : TextButton(
                onPressed: onNotNow,
                style: TextButton.styleFrom(
                  minimumSize: const Size(AppSpacing.huge, AppSpacing.xxxl),
                ),
                child: Text(
                  AppConstants.onboardingNotifyLaterButton,
                  style: style,
                ),
              ),
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.activeIndex});

  static const double _dotSize = 6.0;
  static const double _activeDotWidth = 24.0;

  final int count;
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Page ${activeIndex + 1} of $count',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var index = 0; index < count; index++) ...[
            if (index > 0) AppSpacing.gapW8,
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              width: index == activeIndex ? _activeDotWidth : _dotSize,
              height: _dotSize,
              decoration: BoxDecoration(
                color: index == activeIndex
                    ? AppColors.primary
                    : AppColors.textTertiary.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(_dotSize / 2),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
