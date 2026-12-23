import '../../../../app/theme/app_colors.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

class MembershipSpaceLinks extends StatelessWidget {
  const MembershipSpaceLinks({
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
                  splashColor: AppColors.onBrandHairline,
                  onTap: () => openSpace(section.path),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      children: [
                        Icon(section.icon, size: 22, color: Colors.white),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            section.label,
                            style: AppTypography.caption.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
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
