import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_spacing.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_models.dart';
import '../../domain/networking_messages.dart';
import '../bloc/networking_cubits.dart';

class ProductCategoryPicker extends StatefulWidget {
  const ProductCategoryPicker({
    super.key,
    this.value,
    required this.onChanged,
    this.isRequired = false,
    this.allowGroup = false,
    this.enabled = true,
  });
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool isRequired, allowGroup, enabled;
  @override
  State<ProductCategoryPicker> createState() => _ProductCategoryPickerState();
}

class _ProductCategoryPickerState extends State<ProductCategoryPicker> {
  String? _parentId;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ProductCategoryCubit(context.read<NetworkingRepository>())..load(),
    child: BlocBuilder<ProductCategoryCubit, LoadState<List<ProductCategoryNode>>>(
      builder: (context, state) {
        final roots = state.data ?? const <ProductCategoryNode>[];
        ProductCategoryNode? parent;
        for (final root in roots) {
          if (root.id == _parentId ||
              _parentId == null &&
                  (root.id == widget.value ||
                      root.children.any((leaf) => leaf.id == widget.value))) {
            parent = root;
            break;
          }
        }
        final selected = parent;
        final leafId = selected?.children.any((leaf) => leaf.id == widget.value) == true
            ? widget.value
            : null;
        return FormField<String>(
          key: ValueKey('${widget.value}|${state.loading}|${selected?.id}'),
          initialValue: leafId,
          validator: (_) => !widget.isRequired
              ? null
              : state.loading
              ? 'Đợi tải danh mục sản phẩm.'
              : leafId == null
              ? 'Chọn danh mục sản phẩm đang bật.'
              : null,
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.loading) const LinearProgressIndicator(),
              if (state.failure != null)
                TextButton(
                  onPressed: () => context.read<ProductCategoryCubit>().refresh(),
                  child: Text('${networkingMessage(state.failure!)} Thử tải lại danh mục'),
                ),
              if (!state.loading && state.failure == null && roots.isEmpty)
                const Text('Chưa có danh mục sản phẩm đang bật.'),
              DropdownButtonFormField<String>(
                key: ValueKey('group:${selected?.id}'),
                initialValue: selected?.id,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Nhóm sản phẩm'),
                items: [
                  if (!widget.isRequired)
                    const DropdownMenuItem(value: '', child: Text('Tất cả nhóm')),
                  for (final root in roots)
                    DropdownMenuItem(
                      value: root.id,
                      child: Text(root.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: !widget.enabled || state.loading || state.failure != null
                    ? null
                    : (id) {
                        setState(() => _parentId = id?.isEmpty == true ? null : id);
                        widget.onChanged(widget.allowGroup && id?.isNotEmpty == true ? id : null);
                      },
              ),
              if (selected != null) ...[
                const SizedBox(height: AppSpacing.s3),
                _ProductCategoryPickerContent(selected: selected, leafId: leafId, widget: widget),
              ],
              if (field.hasError)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s2),
                  child: Text(
                    field.errorText!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

class _ProductCategoryPickerContent extends StatelessWidget {
  const _ProductCategoryPickerContent({
    required this.selected,
    required this.leafId,
    required this.widget,
  });

  final ProductCategoryNode selected;
  final String? leafId;
  final ProductCategoryPicker widget;

  @override
  Widget build(BuildContext context) {
    final selected = this.selected;
    final leafId = this.leafId;
    final widget = this.widget;
    return DropdownButtonFormField<String>(
      key: ValueKey('leaf:${selected.id}:$leafId'),
      initialValue: leafId,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Danh mục sản phẩm'),
      items: [
        if (widget.allowGroup)
          const DropdownMenuItem(value: '', child: Text('Tất cả danh mục trong nhóm')),
        for (final leaf in selected.children)
          DropdownMenuItem(
            value: leaf.id,
            child: Text(leaf.name, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: !widget.enabled
          ? null
          : (id) => widget.onChanged(
              id?.isNotEmpty == true
                  ? id
                  : widget.allowGroup
                  ? selected.id
                  : null,
            ),
    );
  }
}
