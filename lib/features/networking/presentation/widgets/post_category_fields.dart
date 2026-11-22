part of 'post_form.dart';

class _PostCategoryFields extends StatelessWidget {
  const _PostCategoryFields({
    required this.categoryId,
    required this.enabled,
    required this.post,
    required this.onChanged,
  });
  final String? categoryId;
  final bool enabled;
  final BusinessNeed? post;
  final ValueChanged<String?> onChanged;
  @override
  Widget build(BuildContext context) {
    final categoryId = this.categoryId;
    final post = this.post;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DHeading('Danh mục sản phẩm'),
        ProductCategoryPicker(
          value: categoryId,
          isRequired: true,
          enabled: enabled,
          onChanged: onChanged,
        ),
        if (post != null && post.productCategory == null)
          const Text('Chọn danh mục để kích hoạt tin'),
        if (post?.productCategory != null) Text('Danh mục đã lưu: ${post!.productCategory!.label}'),
      ],
    );
  }
}
