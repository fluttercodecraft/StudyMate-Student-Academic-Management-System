import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/widgets/custom_card.dart';

/// Reusable quiz card used in Student and Teacher quiz lists.
class QuizCard extends StatelessWidget {
  final String title;
  final String courseName;
  final String metaText;
  final String? footerText;
  final Color iconColor;
  final Color iconBgColor;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? borderColor;

  const QuizCard({
    super.key,
    required this.title,
    required this.courseName,
    required this.metaText,
    this.footerText,
    this.iconColor = AppColors.purple,
    this.iconBgColor = AppColors.purpleLight,
    this.trailing,
    this.onTap,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(15),
      borderColor: borderColor,
      child: Row(
        children: [
          IconBadge(
            icon: Icons.quiz_rounded,
            color: iconColor,
            backgroundColor: iconBgColor,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (courseName.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      courseName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  metaText,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
                if (footerText != null && footerText!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    footerText!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

