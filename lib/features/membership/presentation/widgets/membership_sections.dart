import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';

/// Only the selected section occupies the page; purchases still use their existing callbacks.
class MembershipSections extends StatefulWidget {
  const MembershipSections({
    super.key,
    required this.overview,
    required this.packages,
    required this.history,
    this.needsPayment = false,
    this.suspended = false,
  });

  final List<Widget> overview, packages, history;
  final bool needsPayment;

  /// A suspended membership opens on the history, where the reason is.
  final bool suspended;

  @override
  State<MembershipSections> createState() => _MembershipSectionsState();
}

class _MembershipSectionsState extends State<MembershipSections> {
  late int selected = widget.suspended ? 2 : (widget.needsPayment ? 1 : 0);

  @override
  void didUpdateWidget(MembershipSections oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.suspended) return;
    if (widget.needsPayment && !oldWidget.needsPayment) selected = 1;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            for (final (index, label) in ['Quyền lợi', 'Gói hội viên', 'Lịch sử'].indexed)
              Expanded(
                child: Semantics(
                  selected: selected == index,
                  button: true,
                  child: InkWell(
                    onTap: () => setState(() => selected = index),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: selected == index ? AppColors.primary : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySemiBold.copyWith(
                          color: selected == index
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      ...[widget.overview, widget.packages, widget.history][selected],
    ],
  );
}
