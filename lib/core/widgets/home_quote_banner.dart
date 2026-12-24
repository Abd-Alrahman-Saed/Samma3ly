import 'package:flutter/material.dart';
import 'package:quran_mobile/core/theme/app_colors.dart';

/// Prominent motivational quote banner displayed at the top of the Home screen,
/// tailored by active role (Student vs. Teacher).
class HomeQuoteBanner extends StatelessWidget {
  const HomeQuoteBanner({
    super.key,
    required this.headline,
    required this.subtitle,
    this.accentColor = AppColors.primary,
  });

  const HomeQuoteBanner.student({super.key})
      : headline = 'داوم ولو آية',
        subtitle = 'كل يوم خطوة، وكل آية أثر.',
        accentColor = AppColors.primary;

  const HomeQuoteBanner.teacher({super.key})
      : headline = 'خيركم من تعلّم القرآن وعلّمه',
        subtitle = 'علّم ولو آية',
        accentColor = AppColors.primary;

  final String headline;
  final String subtitle;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$headline — $subtitle',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [
              AppColors.streakBg,
              Color(0xFFFFFDF7),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.streakBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 32,
              height: 3,
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              headline,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Reem Kufi',
                fontSize: 21,
                fontWeight: FontWeight.w700,
                height: 1.35,
                color: accentColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.4,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
