/// Centralized asset paths for icons, images, and animations.
class AppAssets {
  AppAssets._();

  static const String splashLogo = 'assets/images/splash_logo.webp';
  static const String googleLogo = 'assets/images/google.png';
  static const String errorDevices = 'assets/images/error_devices.webp';
  static const String diceLottie = 'assets/lottie/dice.json';

  // Poster walls: one ready-made picture per screen, 360 x 600. No poster is
  // used twice in the app.
  static const String onboardingWall = 'assets/images/posters/wall_onboarding.webp';
  /// Taller version of [onboardingWall] that fills the whole splash screen.
  static const String splashWall = 'assets/images/posters/wall_splash.webp';
  static const String loginWall = 'assets/images/posters/wall_login.webp';

  /// For a sign-in prompt with no preview of its own, such as Feedback.
  static const String signInWall = 'assets/images/posters/wall_sign_in.webp';
}
