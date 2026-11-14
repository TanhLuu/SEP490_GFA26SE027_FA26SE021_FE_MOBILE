import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

class AppUiFilterBarSection extends StatelessWidget {
  const AppUiFilterBarSection({super.key, required this.tokens, required this.onClearAll});

  final List<({String label, void Function() onRemove})> tokens;
  final void Function()? onClearAll;

  @override
  Widget build(BuildContext context) {
    final tokens = this.tokens;
    final onClearAll = this.onClearAll;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s2),
      child: Wrap(
        spacing: AppSpacing.s2,
        runSpacing: AppSpacing.s2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final token in tokens)
            Semantics(
              button: true,
              label: 'Bỏ lọc ${token.label}',
              excludeSemantics: true,
              child: Tooltip(
                message: token.label,
                child: Material(
                  color: AppColors.primarySubtle,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: token.onRemove,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                token.label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryDeep,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.close_rounded, size: 16, color: AppColors.primaryDeep),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (onClearAll != null && tokens.length > 1)
            TextButton(onPressed: onClearAll, child: const Text('Xóa lọc')),
        ],
      ),
    );
  }
}
