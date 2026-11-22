import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../domain/auth_validators.dart';

/// Live checklist of the IAM password policy; status uses icon + text, not color alone.
class PasswordRequirements extends StatelessWidget {
  const PasswordRequirements({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final rule in AuthValidators.passwordRules(value.text))
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s1),
              child: Semantics(
                label: '${rule.label}: ${rule.met ? 'đã đạt' : 'chưa đạt'}',
                excludeSemantics: true,
                child: Row(
                  children: [
                    Icon(
                      rule.met ? Icons.check_circle : Icons.radio_button_unchecked,
                      size: 16,
                      color: rule.met ? AppColors.success : AppColors.textMuted,
                    ),
                    const SizedBox(width: AppSpacing.s2),
                    Flexible(
                      child: Text(
                        rule.label,
                        style: AppTypography.caption.copyWith(
                          color: rule.met ? AppColors.success : AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
