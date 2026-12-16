import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Flutter's license list, with the app's header and colours.
class AppLicensesPage extends StatelessWidget {
  const AppLicensesPage({super.key, this.version});

  final String? version;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final background = context.palette.background;

    return Theme(
      data: theme.copyWith(
        scaffoldBackgroundColor: background,
        // LicensePage paints its list on the card colour.
        cardColor: background,
        appBarTheme: theme.appBarTheme.copyWith(
          backgroundColor: background,
          foregroundColor: context.textPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: AppTextStyles.lg.copyWith(
            fontWeight: FontWeight.bold,
            color: context.textPrimary,
          ),
        ),
      ),
      child: LicensePage(
        applicationName: AppConstants.appName,
        applicationVersion: version ?? AppConstants.defaultAppVersion,
        applicationLegalese: AppConstants.appLegalese,
      ),
    );
  }
}
