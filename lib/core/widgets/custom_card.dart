import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';

/// Shared white card container with consistent border radius, padding, and shadow.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double borderRadius;
  final Color? color;
  final Color? borderColor;
  final bool hasShadow;
  final VoidCallback? onTap;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.only(bottom: 12),
    this.borderRadius = 18,
    this.color,
    this.borderColor,
    this.hasShadow = true,
    this.onTap,
  });

  static BoxDecoration decoration({
    Color color = AppColors.surface,
    double borderRadius = 18,
    Color? borderColor,
    bool hasShadow = true,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(borderRadius),
      border: borderColor != null ? Border.all(color: borderColor) : null,
      boxShadow: hasShadow
          ? const [
              BoxShadow(
                color: AppColors.cardShadow,
                blurRadius: 14,
                offset: Offset(0, 5),
              ),
            ]
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final container = Container(
      margin: onTap == null ? margin : null,
      padding: onTap == null ? padding : null,
      decoration: decoration(
        color: color ?? AppColors.surface,
        borderRadius: borderRadius,
        borderColor: borderColor,
        hasShadow: hasShadow,
      ),
      child: onTap == null
          ? child
          : Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(borderRadius),
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
            ),
    );

    if (onTap == null) return container;
    return Padding(padding: margin, child: container);
  }
}

/// Rounded icon container used across cards and tiles.
class IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color? backgroundColor;
  final double size;
  final double iconSize;
  final double radius;

  const IconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.backgroundColor,
    this.size = 48,
    this.iconSize = 24,
    this.radius = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(icon, color: color, size: iconSize),
    );
  }
}

/// Section title with vertical accent indicator bar.
class SectionHeader extends StatelessWidget {
  final String title;
  final Color accentColor;
  final Widget? trailing;

  const SectionHeader({
    super.key,
    required this.title,
    this.accentColor = AppColors.primary,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Bold form field label used above inputs across forms.
class FormFieldLabel extends StatelessWidget {
  final String text;
  final Color color;

  const FormFieldLabel({
    super.key,
    required this.text,
    this.color = AppColors.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13.5,
          color: color,
        ),
      ),
    );
  }
}

/// Translucent dashboard counter tile used inside gradient headers.
class StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const StatTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.surface, size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.surface,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
