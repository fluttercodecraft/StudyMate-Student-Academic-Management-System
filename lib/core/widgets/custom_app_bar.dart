import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';

/// Unified rounded gradient screen header used across Student, Teacher,
/// Admin, and Academic screens.
class AppGradientHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final Widget? bottom;
  final bool showBack;
  final VoidCallback? onBack;
  final List<Color> gradientColors;
  final double bottomRadius;

  const AppGradientHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    this.bottom,
    this.showBack = true,
    this.onBack,
    this.gradientColors = const [AppColors.primary, AppColors.primaryDark],
    this.bottomRadius = 30,
  });

  /// Preset header colors for Teacher screens.
  static const List<Color> teacherGradient = [
    AppColors.teacherDark,
    AppColors.teacherDarkEnd,
  ];

  /// Preset header colors for Administrator screens.
  static const List<Color> adminGradient = [
    AppColors.adminPrimary,
    AppColors.adminDark,
  ];

  @override
  Widget build(BuildContext context) {
    final double topPad = MediaQuery.of(context).padding.top + 8;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        showBack ? 12 : 20,
        topPad,
        18,
        bottom != null ? 22 : 24,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(bottomRadius),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (showBack)
                IconButton(
                  onPressed: onBack ?? () => Navigator.maybePop(context),
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: AppColors.surface,
                    size: 20,
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.surface,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null)
                trailing!
              else if (icon != null)
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: AppColors.surface, size: 22),
                ),
            ],
          ),
          if (bottom != null) ...[
            const SizedBox(height: 14),
            Padding(
              padding: EdgeInsets.only(left: showBack ? 6 : 0),
              child: bottom!,
            ),
          ],
        ],
      ),
    );
  }
}

