import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

import '../../../app/theme/app_typography.dart';
import 'd_row_surface.dart';

/// A list row: optional leading, title, a quiet line (with an optional colored lead), and a
/// chevron when it opens something; on the page each row is a white sheet ([DRowSurface]).
class DListRow extends StatelessWidget {
  const DListRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.lead,
    this.leadColor,
    this.trailing,
    this.onTap,
    this.last = false,
    this.titleLines = 2,
  });
  final Widget? leading;
  final String title;
  final String? subtitle;

  /// A short colored word before the subtitle (a status or a kind).
  final String? lead;
  final Color? leadColor;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool last;
  final int titleLines;

  @override
  Widget build(BuildContext context) => DRowSurface(
    onTap: onTap,
    last: last,
    child: Row(
      children: [
        if (leading != null) ...[leading!, const SizedBox(width: 14)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: titleLines,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySemiBold.copyWith(fontSize: 15.5, height: 22 / 15.5),
              ),
              if (lead != null || subtitle != null) ...[
                const SizedBox(height: 3),
                Text.rich(
                  TextSpan(
                    children: [
                      if (lead != null)
                        TextSpan(
                          text: lead,
                          style: TextStyle(
                            color: leadColor ?? AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      if (lead != null && subtitle != null) const TextSpan(text: ' · '),
                      if (subtitle != null) TextSpan(text: subtitle),
                    ],
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(fontSize: 13.5, height: 19 / 13.5),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 10), trailing!],
        if (onTap != null && trailing == null)
          Icon(Icons.chevron_right_rounded, color: AppColors.textPlaceholder),
      ],
    ),
  );
}
