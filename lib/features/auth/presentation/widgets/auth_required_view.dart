import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/poster_wall.dart';
import '../../../../core/theme/app_radius.dart';

/// Reusable full-tab prompt displayed when a guest user navigates to a tab
/// requiring an account (e.g. Shows, Movies, Profile).
///
/// Styled like the Login and Onboarding screens: a backdrop under a scrim
/// gradient, bottom-anchored copy and a staggered entrance. The backdrop is
/// [preview] when given (the tab's real UI with sample data, blurred, not
/// tappable and hidden from screen readers), otherwise the poster wall.
class AuthRequiredView extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<String> features;

  /// A sample of the tab's own UI, drawn blurred behind the prompt. It
  /// replaces the poster wall and the [features] card.
  final Widget? preview;
  final IconData? icon;
  final String? badge;
  final bool showPosterWall;
  final ValueNotifier<int>? tabNotifier;
  final int? tabIndex;

  const AuthRequiredView({
    super.key,
    required this.title,
    required this.subtitle,
    this.features = const [],
    this.preview,
    this.icon,
    this.badge,
    this.showPosterWall = true,
    this.tabNotifier,
    this.tabIndex,
  });

  @override
  State<AuthRequiredView> createState() => _AuthRequiredViewState();
}

class _AuthRequiredViewState extends State<AuthRequiredView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _headerSlideAnimation;
  late final Animation<Offset> _cardSlideAnimation;
  late final Animation<Offset> _ctaSlideAnimation;
  late final List<Animation<double>> _checkmarkAnimations;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
    );

    _headerSlideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.15),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.05, 0.60, curve: Curves.easeOutCubic),
      ),
    );

    _cardSlideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.15),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.20, 0.75, curve: Curves.easeOutCubic),
      ),
    );

    _ctaSlideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.15),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 0.90, curve: Curves.easeOutCubic),
      ),
    );

    final totalFeatures = widget.features.length;
    _checkmarkAnimations = List.generate(totalFeatures, (i) {
      final start = (0.28 + (i * 0.12)).clamp(0.0, 0.85);
      final end = (start + 0.35).clamp(0.0, 1.0);
      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(start, end, curve: Curves.elasticOut),
        ),
      );
    });

    widget.tabNotifier?.addListener(_onTabChanged);

    // If no tabNotifier is bound or this tab is currently selected, animate in immediately.
    if (widget.tabNotifier == null ||
        widget.tabNotifier?.value == widget.tabIndex) {
      _controller.forward();
    }
  }

  void _onTabChanged() {
    if (widget.tabNotifier?.value == widget.tabIndex) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    widget.tabNotifier?.removeListener(_onTabChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = context.palette.surface;
    final textColor = context.textPrimary;
    final textSecColor = context.textSecondary;
    final borderColor = context.palette.border;

    final scrimGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: isDark
          ? [
              AppColors.background.withValues(alpha: 0.25),
              AppColors.background.withValues(alpha: 0.65),
              AppColors.background,
              AppColors.background,
            ]
          : [
              AppColors.lightBackground.withValues(alpha: 0.25),
              AppColors.lightBackground.withValues(alpha: 0.70),
              AppColors.lightBackground,
              AppColors.lightBackground,
            ],
      stops: const [0.0, 0.32, 0.52, 1.0],
    );

    return Scaffold(
      backgroundColor: context.palette.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (widget.preview != null) ...[
            _BlurredPreview(child: widget.preview!),
            DecoratedBox(decoration: BoxDecoration(gradient: scrimGradient)),
          ] else if (widget.showPosterWall) ...[
            const PosterWall(AppAssets.signInWall),
            DecoratedBox(decoration: BoxDecoration(gradient: scrimGradient)),
          ],
          SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Spacer(),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.xl,
                              AppSpacing.md,
                              AppSpacing.xl,
                              128.0, // Clearance for the bottom bar
                            ),
                            child: FadeTransition(
                              opacity: _fadeAnimation,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  // Title & Subtitle with slide entrance
                                  SlideTransition(
                                    position: _headerSlideAnimation,
                                    child: Column(
                                      children: [
                                        Text(
                                          widget.title,
                                          textAlign: TextAlign.center,
                                          style: AppTextStyles.posterTitle
                                              .withColor(textColor)
                                              .copyWith(
                                                letterSpacing: 1.0,
                                              ),
                                        ),
                                        AppSpacing.gapH8,
                                        Text(
                                          widget.subtitle,
                                          textAlign: TextAlign.center,
                                          style: AppTextStyles.sm
                                              .withColor(textSecColor)
                                              .copyWith(height: 1.45),
                                        ),
                                      ],
                                    ),
                                  ),
                                  AppSpacing.gapH20,

                                  // Feature Highlights Card
                                  if (widget.features.isNotEmpty &&
                                      widget.preview == null)
                                    SlideTransition(
                                      position: _cardSlideAnimation,
                                      child: Container(
                                        width: double.infinity,
                                        padding: AppSpacing.allMD,
                                        decoration: BoxDecoration(
                                          color: surfaceColor,
                                          borderRadius:
                                              BorderRadius.circular(AppRadius.lg),
                                          border: Border.all(color: borderColor),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: isDark ? 0.35 : 0.05,
                                              ),
                                              blurRadius: 16,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          children: [
                                            for (int i = 0;
                                                i < widget.features.length;
                                                i++) ...[
                                              if (i > 0) AppSpacing.gapH12,
                                              Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Padding(
                                                    padding: const EdgeInsets.only(
                                                      top: 2.0,
                                                    ),
                                                    child: ScaleTransition(
                                                      scale: _checkmarkAnimations[i],
                                                      child: const Icon(
                                                        Icons.check_circle_rounded,
                                                        size: 18,
                                                        color:
                                                            AppColors.brandGreen,
                                                      ),
                                                    ),
                                                  ),
                                                  AppSpacing.gapW12,
                                                  Expanded(
                                                    child: FadeTransition(
                                                      opacity: _checkmarkAnimations[i],
                                                      child: Text(
                                                        widget.features[i],
                                                        style: AppTextStyles
                                                            .smMedium
                                                            .withColor(textColor)
                                                            .copyWith(
                                                              height: 1.35,
                                                            ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  AppSpacing.gapH24,

                                  // Sign-in CTA & subtitle
                                  SlideTransition(
                                    position: _ctaSlideAnimation,
                                    child: Column(
                                      children: [
                                        const AuthGoogleSignInButton(),
                                        AppSpacing.gapH12,
                                        Text(
                                          'Sync your progress seamlessly across devices.',
                                          textAlign: TextAlign.center,
                                          style: AppTextStyles.xs.withColor(
                                            AppColors.textTertiary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// The tab preview behind a guest prompt: blurred enough that the layout
/// reads but the sample text doesn't, and inert, so taps and screen readers
/// go straight to the prompt on top.
class _BlurredPreview extends StatelessWidget {
  const _BlurredPreview({required this.child});

  final Widget child;

  static const double sigma = 6.0;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(
            sigmaX: sigma,
            sigmaY: sigma,
            tileMode: TileMode.decal,
          ),
          child: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Standalone Google Sign-in button with state loading/error handling.
class AuthGoogleSignInButton extends StatelessWidget {
  final VoidCallback? onSuccess;

  /// False when the parent shows sign-in errors itself.
  final bool showErrors;

  const AuthGoogleSignInButton({
    super.key,
    this.onSuccess,
    this.showErrors = true,
  });

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is Authenticated) {
          onSuccess?.call();
        } else if (state is AuthError &&
            showErrors &&
            // Under a sign-in sheet, that sheet shows the error.
            (ModalRoute.of(context)?.isCurrent ?? true)) {
          AppSnackbar.showError(context, state.message);
        }
      },
      builder: (context, state) {
        final isLoading = state is AuthLoginLoading || state is AuthLoading;

        return ElevatedButton(
          onPressed: isLoading
              ? null
              : () => context.read<AuthCubit>().signInWithGoogle(),
          style: ElevatedButton.styleFrom(
            backgroundColor: context.primary,
            foregroundColor: context.onPrimary,
            disabledBackgroundColor: context.primary.withValues(alpha: 0.5),
            disabledForegroundColor: context.onPrimary.withValues(
              alpha: 0.5,
            ),
            minimumSize: const Size.fromHeight(54.0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            elevation: 0,
          ),
          child: isLoading
              ? SizedBox(
                  width: AppSpacing.xl,
                  height: AppSpacing.xl,
                  child: CircularProgressIndicator.adaptive(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      context.onPrimary,
                    ),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      AppAssets.googleLogo,
                      width: AppSpacing.xl,
                      height: AppSpacing.xl,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.login,
                        size: AppSpacing.xl,
                        color: context.onPrimary,
                      ),
                    ),
                    AppSpacing.gapW12,
                    Flexible(
                      child: Text(
                        'Continue with Google',
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.mdBold.withColor(
                          context.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

/// Modal bottom sheet shown when a guest user tries to perform a protected action
/// (such as adding to watchlist, rating, marking watched).
class AuthRequiredBottomSheet extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const AuthRequiredBottomSheet({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon = Icons.lock_outline_rounded,
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String subtitle,
    IconData icon = Icons.lock_outline_rounded,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) =>
          AuthRequiredBottomSheet(title: title, subtitle: subtitle, icon: icon),
    );
  }

  @override
  State<AuthRequiredBottomSheet> createState() =>
      _AuthRequiredBottomSheetState();
}

class _AuthRequiredBottomSheetState extends State<AuthRequiredBottomSheet> {
  /// Shown in the sheet: a snackbar would appear behind it.
  String? _errorMessage;

  void _close() {
    // Not while already closing: that would also pop the page below.
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.of(context).pop();
    }
  }

  void _onAuthState(BuildContext context, AuthState state) {
    if (state is AuthError) {
      setState(() => _errorMessage = state.message);
    } else if (state is AuthLoginLoading && _errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final surfaceColor = context.palette.surfaceElevated;
    final textColor = context.textPrimary;
    final textSecColor = context.textSecondary;

    return BlocListener<AuthCubit, AuthState>(
      listener: _onAuthState,
      child: Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: AppBottomSheet.borderRadius,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                const AppSheetHandle(),
                AppSpacing.gapH24,

                // Icon
                AppSheetIcon(icon: widget.icon),
                AppSpacing.gapH16,

                // Title
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.lg
                      .withColor(textColor)
                      .copyWith(fontWeight: FontWeight.bold),
                ),
                AppSpacing.gapH8,

                // Subtitle
                Text(
                  widget.subtitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.sm
                      .withColor(textSecColor)
                      .copyWith(height: 1.4),
                ),
                AppSpacing.gapH24,

                // Sign In Button
                AuthGoogleSignInButton(onSuccess: _close, showErrors: false),
                if (_errorMessage != null) ...[
                  AppSpacing.gapH12,
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.sm.withColor(
                        context.isLight
                            ? AppColors.lightOnErrorContainer
                            : AppColors.errorSoft,
                      ),
                    ),
                  ),
                ],
                AppSpacing.gapH8,
                TextButton(
                  onPressed: _close,
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(AppSpacing.xxxl),
                  ),
                  child: Text(
                    'Not now',
                    style: AppTextStyles.smMedium.withColor(textSecColor),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
