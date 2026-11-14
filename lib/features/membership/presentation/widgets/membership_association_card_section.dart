import 'package:flutter/material.dart';

import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

class MembershipAssociationCardSection extends StatelessWidget {
  const MembershipAssociationCardSection({
    super.key,
    required this.sections,
    required this.name,
    required this.openSpace,
  });

  final List<({IconData icon, String label, String path})> sections;
  final String name;

  final void Function(String) openSpace;

  @override
  Widget build(BuildContext context) {
    final sections = this.sections;
    final name = this.name;
    final openSpace = this.openSpace;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Row(
        children: [
          for (final section in sections)
            Expanded(
              child: Semantics(
                button: true,
                label: '${section.label} của $name',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: AppRadius.md,
                  splashColor: const Color(0x1FFFFFFF),
                  onTap: () => openSpace(section.path),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      children: [
                        Icon(section.icon, size: 22, color: Colors.white),
                        const SizedBox(height: 4),
                        Text(
                          section.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
