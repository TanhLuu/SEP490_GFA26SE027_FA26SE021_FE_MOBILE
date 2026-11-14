part of 'connection_list_workspace.dart';

class _ConnectionWorkspaceSection extends StatelessWidget {
  const _ConnectionWorkspaceSection({
    required this.tenantId,
    required this.scope,
    required this.onChangedCallback0,
  });

  final String? tenantId;
  final CommunityScopeState scope;

  final void Function(String) onChangedCallback0;

  @override
  Widget build(BuildContext context) {
    final tenantId = this.tenantId;
    final scope = this.scope;
    final onChangedCallback0 = this.onChangedCallback0;
    return ParticipationViewFilter(
      label: 'Hiệp hội',
      value: tenantId ?? '',
      options: {'': 'Tất cả hiệp hội', for (final a in scope.associations) a.tenantId: a.name},
      onChanged: onChangedCallback0,
    );
  }
}
