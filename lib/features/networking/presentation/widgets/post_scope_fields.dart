part of 'post_form.dart';

class _PostScopeFields extends StatelessWidget {
  const _PostScopeFields({
    required this.associations,
    required this.scopes,
    required this.enabled,
    required this.onToggle,
  });
  final List<CommunityAssociation> associations;
  final Set<String> scopes;
  final bool enabled;
  final void Function(String, bool?) onToggle;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (associations.length == 1 &&
          scopes.length == 1 &&
          scopes.contains(associations.single.tenantId))
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
          child: Text('Đăng trong ${associations.single.name}'),
        )
      else ...[
        const DHeading('Hiệp hội đăng bài'),
        for (final a in associations)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(a.name),
            value: scopes.contains(a.tenantId),
            onChanged: enabled ? (v) => onToggle(a.tenantId, v) : null,
          ),
      ],
    ],
  );
}
