import '../../domain/networking_models.dart';
import 'product_category_picker.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../../../../app/theme/app_typography.dart';

/// The product group filter as a pill: it opens the group and category choice in a sheet and,
/// once set, can be cleared in place.
class CategoryFilterPill extends StatelessWidget {
  const CategoryFilterPill({super.key, required this.value, required this.onChanged});
  final ProductCategoryNode? value;
  final ValueChanged<ProductCategoryNode?> onChanged;

  @override
  Widget build(BuildContext context) {
    final active = value != null;
    // The sheet outlives the page's rebuilds, so it follows the choice itself.
    var chosen = value;
    final foreground = active ? AppColors.onPrimary : AppColors.textPrimary;
    return Material(
      color: active ? AppColors.primary : AppColors.subtle,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          builder: (sheet) => SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(sheet).bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Lọc theo nhóm sản phẩm', style: AppTypography.titleMedium),
                  const SizedBox(height: 12),
                  StatefulBuilder(
                    builder: (_, update) => ProductCategoryPicker(
                      value: chosen?.id,
                      allowGroup: true,
                      onChanged: (_) {},
                      onSelected: (node) {
                        update(() => chosen = node);
                        onChanged(node);
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => Navigator.of(sheet).pop(),
                    child: const Text('Xong'),
                  ),
                ],
              ),
            ),
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 34),
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, 6, active ? 6 : 8, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.category_outlined, size: 16, color: foreground),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Text(
                    value?.name ?? 'Nhóm sản phẩm',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySemiBold.copyWith(fontSize: 13, color: foreground),
                  ),
                ),
                if (active)
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => onChanged(null),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Icon(Icons.close_rounded, size: 16, color: foreground),
                    ),
                  )
                else ...[
                  const SizedBox(width: 2),
                  Icon(Icons.expand_more_rounded, size: 16, color: foreground),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
