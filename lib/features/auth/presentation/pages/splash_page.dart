import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

/// Shown while the stored session is being restored.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Semantics(
          liveRegion: true,
          label: 'Đang khôi phục phiên đăng nhập',
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('BizConnect', style: AppTypography.titleLarge),
              SizedBox(height: AppSpacing.s6),
              SizedBox.square(
                dimension: 28,
                child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
