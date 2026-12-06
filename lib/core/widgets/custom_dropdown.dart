import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/widgets/custom_text_field.dart';

/// Reusable dropdown form field matching StudyMate's input decoration style.
class AppDropdown<T> extends StatelessWidget {
  final T? value;
  final String? label;
  final String? hint;
  final IconData? prefixIcon;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? Function(T?)? validator;
  final Color focusColor;
  final bool isDense;

  const AppDropdown({
    super.key,
    required this.value,
    this.label,
    this.hint,
    this.prefixIcon,
    required this.items,
    required this.onChanged,
    this.validator,
    this.focusColor = AppColors.primary,
    this.isDense = false,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      items: items,
      onChanged: onChanged,
      validator: validator,
      decoration: AppInputDecoration.build(
        labelText: label,
        hintText: hint,
        prefixIcon: prefixIcon,
        focusColor: focusColor,
        isDense: isDense,
      ),
    );
  }
}

