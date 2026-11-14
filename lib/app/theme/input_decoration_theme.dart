import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_typography.dart';

InputDecorationTheme createInputDecorationTheme(OutlineInputBorder inputBorder) =>
    InputDecorationTheme(
      filled: true,
      fillColor: AppColors.inputFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      hintStyle: AppTypography.bodyLarge.copyWith(color: AppColors.textPlaceholder),
      labelStyle: AppTypography.bodyLarge.copyWith(color: AppColors.textSecondary),
      floatingLabelStyle: AppTypography.bodyMedium.copyWith(
        color: AppColors.textSecondary,
        fontWeight: FontWeight.w500,
      ),
      helperStyle: AppTypography.caption,
      errorStyle: AppTypography.caption.copyWith(color: AppColors.dangerAction),
      errorMaxLines: 3,
      helperMaxLines: 3,
      prefixIconColor: AppColors.textMuted,
      suffixIconColor: AppColors.textMuted,
      border: inputBorder,
      enabledBorder: inputBorder,
      disabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: inputBorder.copyWith(borderSide: BorderSide(color: AppColors.dangerAction)),
      focusedErrorBorder: inputBorder.copyWith(
        borderSide: BorderSide(color: AppColors.dangerAction, width: 1.6),
      ),
    );
