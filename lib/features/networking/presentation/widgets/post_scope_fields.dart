part of 'post_form.dart';

/// The associations the post is shown in, first in the form so the owner always sees where it
/// goes: a tag in the association's colour when there is only one, otherwise a choice.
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
          scopes.contains(associations.single.tenantId)) ...[
        const DHeading('Đăng trong hiệp hội', top: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: _AssociationTag(association: associations.single),
        ),
      ] else ...[
        const DHeading('Đăng trong hiệp hội nào?', top: 8),
        Text('Bài hiện với hội viên của các hiệp hội được chọn.', style: AppTypography.caption),
        for (final a in associations)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Row(
              children: [
                AssociationTint(
                  tenantId: a.tenantId,
                  builder: (context, color) => Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: associationTagColors(color).text,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(a.name)),
              ],
            ),
            value: scopes.contains(a.tenantId),
            onChanged: enabled ? (v) => onToggle(a.tenantId, v) : null,
          ),
      ],
    ],
  );
}

class _AssociationTag extends StatelessWidget {
  const _AssociationTag({required this.association});
  final CommunityAssociation association;

  @override
  Widget build(BuildContext context) => AssociationTint(
    tenantId: association.tenantId,
    builder: (context, color) {
      final (:text, :fill) = associationTagColors(color);
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(999)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.groups_rounded, size: 18, color: text),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                association.name,
                style: AppTypography.bodyMedium.copyWith(color: text, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
    },
  );
}
