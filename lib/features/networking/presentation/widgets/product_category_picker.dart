import '../../../../core/bloc/load_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_models.dart';
import '../../domain/networking_messages.dart';
import '../bloc/networking_blocs.dart';

class ProductCategoryPicker extends StatefulWidget {
  const ProductCategoryPicker({
    super.key,
    this.value,
    required this.onChanged,
    this.onSelected,
    this.isRequired = false,
    this.allowGroup = false,
    this.enabled = true,
  });
  final String? value;
  final ValueChanged<String?> onChanged;

  /// The chosen group or category itself, for a caller that shows its name.
  final ValueChanged<ProductCategoryNode?>? onSelected;
  final bool isRequired, allowGroup, enabled;
  @override
  State<ProductCategoryPicker> createState() => _ProductCategoryPickerState();
}

class _ProductCategoryPickerState extends State<ProductCategoryPicker> {
  String? _parentId;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ProductCategoryBloc(context.read<NetworkingRepository>())..add(LoadRequested()),
    child: BlocBuilder<ProductCategoryBloc, LoadState<List<ProductCategoryNode>>>(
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
              ? 'Vui lòng chọn danh mục sản phẩm đang bật.'
              : null,
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.loading) const LinearProgressIndicator(),
              if (state.failure != null)
                TextButton(
                  onPressed: () =>
                      context.read<ProductCategoryBloc>().add(LoadRequested(fresh: true)),
                  child: Text('${networkingMessage(state.failure!)} Thử tải lại danh mục'),
                ),
              if (!state.loading && state.failure == null && roots.isEmpty)
                const Text('Chưa có danh mục sản phẩm đang bật.'),
              _GroupCategoryField(
                roots: roots,
                selectedId: selected?.id,
                offerAll: !widget.isRequired,
                onChanged: !widget.enabled || state.loading || state.failure != null
                    ? null
                    : (id) {
                        setState(() => _parentId = id?.isEmpty == true ? null : id);
                        final group = widget.allowGroup
                            ? roots.where((root) => root.id == id).firstOrNull
                            : null;
                        widget.onChanged(group?.id);
                        widget.onSelected?.call(group);
                      },
              ),
              if (selected != null) ...[
                const SizedBox(height: AppSpacing.s3),
                _LeafCategoryField(
                  selected: selected,
                  leafId: leafId,
                  allowGroup: widget.allowGroup,
                  enabled: widget.enabled,
                  onChanged: (id) {
                    widget.onChanged(id);
                    widget.onSelected?.call(
                      [selected, ...selected.children].where((node) => node.id == id).firstOrNull,
                    );
                  },
                ),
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

class _LeafCategoryField extends StatelessWidget {
  const _LeafCategoryField({
    required this.selected,
    required this.leafId,
    required this.allowGroup,
    required this.enabled,
    required this.onChanged,
  });

  final ProductCategoryNode selected;
  final String? leafId;
  final bool allowGroup, enabled;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      key: ValueKey('leaf:${selected.id}:$leafId'),
      initialValue: leafId,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Danh mục sản phẩm'),
      items: [
        if (allowGroup)
          const DropdownMenuItem(value: '', child: Text('Tất cả danh mục trong nhóm')),
        for (final leaf in selected.children)
          DropdownMenuItem(
            value: leaf.id,
            child: Text(leaf.name, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: !enabled
          ? null
          : (id) => onChanged(
              id?.isNotEmpty == true
                  ? id
                  : allowGroup
                  ? selected.id
                  : null,
            ),
    );
  }
}

/// Top-level product group; "Tất cả nhóm" is offered when a category is optional.
class _GroupCategoryField extends StatelessWidget {
  const _GroupCategoryField({
    required this.roots,
    required this.selectedId,
    required this.offerAll,
    required this.onChanged,
  });
  final List<ProductCategoryNode> roots;
  final String? selectedId;
  final bool offerAll;
  final ValueChanged<String?>? onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    key: ValueKey('group:$selectedId'),
    initialValue: selectedId,
    isExpanded: true,
    decoration: const InputDecoration(labelText: 'Nhóm sản phẩm'),
    items: [
      if (offerAll) const DropdownMenuItem(value: '', child: Text('Tất cả nhóm')),
      for (final root in roots)
        DropdownMenuItem(
          value: root.id,
          child: Text(root.name, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: onChanged,
  );
}
