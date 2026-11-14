part of 'connection_list_workspace.dart';

class _ConnectionAssociationFilter extends StatelessWidget {
  const _ConnectionAssociationFilter({
    required this.tenantId,
    required this.scope,
    required this.onChanged,
  });

  final String? tenantId;
  final CommunityScopeState scope;
  final void Function(String) onChanged;

  @override
  Widget build(BuildContext context) {
    return ParticipationViewFilter(
      label: 'Hiệp hội',
      value: tenantId ?? '',
      options: {'': 'Tất cả hiệp hội', for (final a in scope.associations) a.tenantId: a.name},
      onChanged: onChanged,
    );
  }
}
