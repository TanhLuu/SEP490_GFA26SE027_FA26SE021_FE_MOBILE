part of 'verification_case_card.dart';

class _CaseUploadFields extends StatelessWidget {
  const _CaseUploadFields({
    required this.view,
    required this.selected,
    required this.writable,
    required this.onChanged,
    required this.onUpload,
  });
  final VerificationCaseView view;
  final String? selected;
  final bool writable;
  final ValueChanged<String?> onChanged;
  final VoidCallback onUpload;
  @override
  Widget build(BuildContext context) {
    final uploadable = view.uploadableDocuments.where(
      (type) =>
          !view.documents.any((doc) => doc.submitted != true && doc.documentType == type.code),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s3,
      children: [
        DropdownButtonFormField<String>(
          isExpanded: true,
          itemHeight: null,
          isDense: MediaQuery.textScalerOf(context).scale(14) <= 18,
          initialValue: selected,
          decoration: const InputDecoration(labelText: 'Loại giấy tờ'),
          items: [
            for (final type in uploadable)
              DropdownMenuItem(value: type.code, child: Text(type.name)),
          ],
          onChanged: onChanged,
        ),
        OutlinedButton(onPressed: writable ? onUpload : null, child: const Text('Tải giấy tờ lên')),
      ],
    );
  }
}
