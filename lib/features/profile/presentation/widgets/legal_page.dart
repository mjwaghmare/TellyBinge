import 'package:flutter/material.dart';

import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_nav_buttons.dart';

/// One heading and its text. Lines in [body] that start with "• " are laid out
/// as list items.
class LegalSection {
  const LegalSection({required this.title, required this.body});

  final String title;
  final String body;
}

/// The plain reading layout shared by the Privacy Policy and the Terms:
/// headings and text, no cards or badges.
class LegalPage extends StatelessWidget {
  const LegalPage({
    super.key,
    required this.title,
    required this.effectiveDate,
    required this.intro,
    required this.sections,
  });

  final String title;
  final String effectiveDate;
  final String intro;
  final List<LegalSection> sections;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        backgroundColor: context.palette.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Text(
          title,
          style: AppTextStyles.lg.copyWith(
            fontWeight: FontWeight.bold,
            color: context.textPrimary,
          ),
        ),
        leading: AppBackButton(
          onPressed: () {
            AppHaptics.lightImpact();
            Navigator.pop(context);
          },
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.xxl,
        ),
        children: [
          Text(
            'Effective date: $effectiveDate',
            style: AppTextStyles.xs.copyWith(color: context.textSecondary),
          ),
          AppSpacing.gapH12,
          _LegalText(intro),
          for (final section in sections) ...[
            AppSpacing.gapH24,
            Semantics(
              header: true,
              child: Text(
                section.title,
                style: AppTextStyles.mdBold.copyWith(
                  color: context.textPrimary,
                ),
              ),
            ),
            AppSpacing.gapH8,
            _LegalText(section.body),
          ],
        ],
      ),
    );
  }
}

class _LegalText extends StatelessWidget {
  const _LegalText(this.text);

  static const _bullet = '• ';

  final String text;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.sm.copyWith(
      color: context.textSecondary,
      height: 1.5,
    );
    final lines = text.split('\n').where((line) => line.trim().isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, line) in lines.indexed)
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : AppSpacing.xs),
            child: line.startsWith(_bullet)
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(child: Text(_bullet, style: style)),
                      AppSpacing.gapW4,
                      Expanded(
                        child: Text(
                          line.substring(_bullet.length),
                          style: style,
                        ),
                      ),
                    ],
                  )
                : Text(line, style: style),
          ),
      ],
    );
  }
}
