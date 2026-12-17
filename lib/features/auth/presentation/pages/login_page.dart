import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import '../widgets/login_poster_wall.dart';
import '../../../profile/presentation/pages/privacy_policy_page.dart';
import '../../../profile/presentation/pages/terms_and_conditions_page.dart';
import '../../../../core/theme/app_radius.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  /// Fades the poster wall into the canvas so the copy and buttons in the lower
  /// half sit on solid colour rather than on artwork.
  static final LinearGradient _scrim = LinearGradient(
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

  void _openTerms() {
    AppHaptics.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const TermsAndConditionsPage(),
      ),
    );
  }

  void _openPrivacy() {
    AppHaptics.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const PrivacyPolicyPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isCrowded =
        media.textScaler.scale(10) > 12 || media.size.height < 700;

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
            const LoginPosterWall(),
            DecoratedBox(decoration: BoxDecoration(gradient: _scrim)),
            // With large text or a short screen the copy reaches up to where
            // the fade is thin, so the posters are dimmed further.
            if (isCrowded)
              ColoredBox(color: AppColors.background.withValues(alpha: 0.6)),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Padding(
                      padding: AppSpacing.allXL,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // On most phones the fade is not solid this high up, so the
                          // logo brings its own shade to stand clear of the posters.
                          DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.background.withValues(alpha: 0.9),
                                  blurRadius: AppSpacing.xl,
                                  spreadRadius: AppSpacing.sm,
                                ),
                              ],
                            ),
                            child: Image.asset(
                              AppAssets.splashLogo,
                              width: AppSpacing.huge,
                              height: AppSpacing.huge,
                              excludeFromSemantics: true,
                            ),
                          ),
                          AppSpacing.gapH12,
                          Text(
                            'Everything you watch, in one place.',
                            style: AppTextStyles.display,
                          ),
                          AppSpacing.gapH16,
                          Text(
                            "Track your progress, see what's coming out, and find "
                            'something new to watch.',
                            style: AppTextStyles.md
                                .withColor(AppColors.textSecondary)
                                .copyWith(height: 1.5),
                          ),
                          AppSpacing.gapH32,
                          const _GoogleSignInButton(),
                          AppSpacing.gapH20,
                          const _OrDivider(),
                          AppSpacing.gapH12,
                          const _BrowseWithoutAccountButton(),
                          AppSpacing.gapH12,
                          // The sentence is split on purpose: the links are 48 dp tall
                          // buttons, so letting it wrap freely left a big gap above
                          // whichever link fell onto the second line.
                          SizedBox(
                            width: double.infinity,
                            child: Text(
                              'By continuing you agree to our',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.xs.withColor(
                                AppColors.textTertiary,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                _LegalLink(label: 'Terms', onTap: _openTerms),
                                Text(
                                  'and',
                                  style: AppTextStyles.xs.withColor(
                                    AppColors.textTertiary,
                                  ),
                                ),
                                _LegalLink(
                                  label: 'Privacy Policy',
                                  onTap: _openPrivacy,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegalLink extends StatelessWidget {
  const _LegalLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primaryLight,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: AppTextStyles.xsBold,
      ),
      child: Text(label),
    );
  }
}

class _GoogleSignInButton extends StatelessWidget {
  const _GoogleSignInButton();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthError) {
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
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.darkBackground,
            disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
            disabledForegroundColor: AppColors.darkBackground.withValues(
              alpha: 0.5,
            ),
            minimumSize: const Size.fromHeight(56.0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            elevation: 0,
          ),
          child: isLoading
              ? const SizedBox(
                  width: AppSpacing.xl,
                  height: AppSpacing.xl,
                  child: CircularProgressIndicator.adaptive(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.darkBackground,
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
                    ),
                    AppSpacing.gapW12,
                    Flexible(
                      child: Text(
                        'Continue with Google',
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.mdBold.withColor(
                          AppColors.darkBackground,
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

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    Widget line() => Expanded(
      child: ColoredBox(
        color: AppColors.textTertiary.withValues(alpha: 0.4),
        child: const SizedBox(height: 1),
      ),
    );

    return Row(
      children: [
        line(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            'OR',
            style: AppTextStyles.xsMedium
                .withColor(AppColors.textTertiary)
                .copyWith(letterSpacing: 1.2),
          ),
        ),
        line(),
      ],
    );
  }
}

class _BrowseWithoutAccountButton extends StatelessWidget {
  const _BrowseWithoutAccountButton();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: TextButton(
        onPressed: () => context.read<AuthCubit>().continueAsGuest(),
        style: TextButton.styleFrom(
          minimumSize: const Size.fromHeight(48.0),
          padding: const EdgeInsets.symmetric(vertical: 6.0),
          visualDensity: VisualDensity.compact,
          foregroundColor: AppColors.textSecondary,
        ),
        child: Text(
          'Continue as guest',
          style: AppTextStyles.mdMedium.withColor(AppColors.textSecondary),
        ),
      ),
    );
  }
}
