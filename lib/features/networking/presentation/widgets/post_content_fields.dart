part of 'post_form.dart';

class _PostContentFields extends StatelessWidget {
  const _PostContentFields({required this.title, required this.description, required this.enabled});
  final TextEditingController title, description;
  final bool enabled;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const DHeading('Nội dung'),
      TextFormField(
        controller: title,
        enabled: enabled,
        maxLength: 250,
        decoration: const InputDecoration(labelText: 'Tiêu đề'),
        validator: (v) => v == null || v.trim().isEmpty ? 'Vui lòng nhập tiêu đề.' : null,
      ),
      const SizedBox(height: AppSpacing.s4),
      TextFormField(
        controller: description,
        enabled: enabled,
        maxLines: 5,
        maxLength: 4000,
        decoration: const InputDecoration(
          labelText: 'Mô tả',
          hintText: 'Nhu cầu, quy cách, kỹ thuật hoặc chứng nhận cần có.',
        ),
        validator: (v) => v == null || v.trim().isEmpty ? 'Vui lòng nhập nội dung.' : null,
      ),
      const SizedBox(height: AppSpacing.s3),
    ],
  );
}
