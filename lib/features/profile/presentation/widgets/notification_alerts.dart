import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../cubit/settings_cubit.dart';

/// Wording shared by the Notifications page and Settings.
class NotificationAlertsText {
  NotificationAlertsText._();

  static const String offTitle = 'Notifications are off';
  static const String blockedTitle = 'Your phone is blocking notifications';
  static const String turnOn = 'Turn on notifications';
  static const String openPhoneSettings = 'Open phone settings';
}

/// Asks for permission and turns alerts on. Afterwards the [SettingsCubit]
/// state says how it went: on, or blocked by the phone.
Future<void> turnOnAlerts(BuildContext context) async {
  unawaited(AppHaptics.lightImpact());
  try {
    await context.read<SettingsCubit>().toggleNotifications(true);
  } catch (e) {
    debugPrint('Could not turn on notifications: $e');
    if (context.mounted) {
      AppSnackbar.showError(context, "Couldn't turn on notifications");
    }
  }
}

/// Opens the phone's notification settings for this app.
/// [NotificationAccessWatcher] picks up the answer on the way back.
///
/// Pass [settings] from a snackbar: it can outlive the page that showed it.
Future<void> openPhoneNotificationSettings(
  BuildContext context, {
  SettingsCubit? settings,
}) async {
  unawaited(AppHaptics.lightImpact());
  final cubit = settings ?? context.read<SettingsCubit>();
  final opened = await cubit.openPhoneNotificationSettings();
  if (!opened && context.mounted) {
    AppSnackbar.showError(
      context,
      "Couldn't open your phone's settings. Open them yourself and allow "
      'notifications for PopVerse.',
    );
  }
}

/// Checks whether the phone allows notifications when the app starts and each
/// time it comes back to the front, e.g. from the phone's settings. Wraps the
/// whole app, so alerts are scheduled again whichever page is open.
class NotificationAccessWatcher extends StatefulWidget {
  final Widget child;

  const NotificationAccessWatcher({super.key, required this.child});

  @override
  State<NotificationAccessWatcher> createState() =>
      _NotificationAccessWatcherState();
}

class _NotificationAccessWatcherState extends State<NotificationAccessWatcher> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _refresh();
  }

  void _refresh() {
    unawaited(context.read<SettingsCubit>().refreshNotificationAccess());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Shown above earlier notifications while no new ones can arrive.
class NotificationAlertsBanner extends StatelessWidget {
  final bool isBlocked;
  final VoidCallback onPressed;

  const NotificationAlertsBanner({
    super.key,
    required this.isBlocked,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: context.palette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.notifications_off_outlined,
            size: 20,
            color: context.textSecondary,
          ),
          AppSpacing.gapW12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isBlocked
                      ? NotificationAlertsText.blockedTitle
                      : NotificationAlertsText.offTitle,
                  style: AppTextStyles.smMedium.copyWith(
                    color: context.textPrimary,
                  ),
                ),
                TextButton(
                  onPressed: onPressed,
                  style: TextButton.styleFrom(
                    foregroundColor: context.primary,
                    padding: EdgeInsets.zero,
                    alignment: AlignmentDirectional.centerStart,
                    textStyle: AppTextStyles.smBold,
                  ),
                  child: Text(
                    isBlocked
                        ? NotificationAlertsText.openPhoneSettings
                        : NotificationAlertsText.turnOn,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
