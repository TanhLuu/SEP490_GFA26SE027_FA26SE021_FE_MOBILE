import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';

/// A small translucent pill on the association card.
class MembershipCardPill extends StatelessWidget {
  const MembershipCardPill({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0x29FFFFFF),
    shape: const StadiumBorder(),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
    ),
  );
}
