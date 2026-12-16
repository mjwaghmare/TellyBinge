import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// The app's one back button. Pops the current route unless [onPressed] is set.
///
/// Use [AppBackButton.onImage] over hero images and other dark backdrops.
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onPressed}) : _onImage = false;

  const AppBackButton.onImage({super.key, this.onPressed}) : _onImage = true;

  static const IconData icon = Icons.arrow_back_ios_new_rounded;
  static const double iconSize = 20.0;

  final VoidCallback? onPressed;
  final bool _onImage;

  @override
  Widget build(BuildContext context) => _NavButton(
    icon: icon,
    iconSize: iconSize,
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    color: context.textPrimary,
    onImage: _onImage,
    onPressed: onPressed ?? () => Navigator.pop(context),
  );
}

/// The app's one close button, for sheets, viewers and dismissible cards.
/// Pops the current route unless [onPressed] is set.
///
/// Not for clearing a text field: that is `Icons.cancel_rounded`, size 18.
class AppCloseButton extends StatelessWidget {
  const AppCloseButton({
    super.key,
    this.onPressed,
    this.tooltip,
    this.enabled = true,
  }) : _onImage = false;

  /// White on a dark circle, for images and other dark backdrops.
  const AppCloseButton.onImage({super.key, this.onPressed, this.tooltip})
    : enabled = true,
      _onImage = true;

  static const IconData icon = Icons.close_rounded;
  static const double iconSize = 22.0;

  final VoidCallback? onPressed;

  /// Defaults to "Close".
  final String? tooltip;
  final bool enabled;
  final bool _onImage;

  @override
  Widget build(BuildContext context) => _NavButton(
    icon: icon,
    iconSize: iconSize,
    tooltip: tooltip ?? MaterialLocalizations.of(context).closeButtonTooltip,
    color: context.textSecondary,
    onImage: _onImage,
    onPressed: enabled ? onPressed ?? () => Navigator.pop(context) : null,
  );
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.iconSize,
    required this.tooltip,
    required this.color,
    required this.onImage,
    required this.onPressed,
  });

  final IconData icon;
  final double iconSize;
  final String tooltip;
  final Color color;
  final bool onImage;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(
        width: kMinInteractiveDimension,
        height: kMinInteractiveDimension,
      ),
      style: onImage
          ? IconButton.styleFrom(
              backgroundColor: Colors.black.withValues(alpha: 0.6),
              shape: const CircleBorder(),
            )
          : null,
      icon: Icon(
        icon,
        size: iconSize,
        color: onImage
            ? AppColors.textOnPrimary
            : onPressed == null
            ? context.textTertiary
            : color,
      ),
      onPressed: onPressed,
    );
  }
}
