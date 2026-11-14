part of 'connection_list_workspace.dart';

class _PartnerSearchField extends StatelessWidget {
  const _PartnerSearchField({required this.search, required this.filter});

  final TextEditingController search;
  final void Function() filter;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: search,
      maxLength: 200,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => filter(),
      decoration: InputDecoration(
        hintText: 'Tìm đối tác theo tên hoặc ngành',
        counterText: '',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: IconButton(
          tooltip: 'Tìm đối tác',
          onPressed: filter,
          icon: const Icon(Icons.arrow_forward_rounded),
        ),
      ),
    );
  }
}
