part of 'connection_list_workspace.dart';

class _ConnectionWorkspaceContent extends StatelessWidget {
  const _ConnectionWorkspaceContent({required this.search, required this.filter});

  final TextEditingController search;

  final void Function() filter;

  @override
  Widget build(BuildContext context) {
    final search = this.search;
    final filter = this.filter;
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
