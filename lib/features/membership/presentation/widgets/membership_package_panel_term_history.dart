import '../../domain/package_subscription_view.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import 'membership_package_panel_term_row.dart';
import '../pages/membership_package_panel_helpers.dart';

/// Past terms, one compact row each; the first three show, the rest behind "Xem tất cả".
class MembershipPackagePanelTermHistory extends StatefulWidget {
  const MembershipPackagePanelTermHistory({
    super.key,
    required this.terms,
    required this.busy,
    required this.id,
    this.footer,
  });
  final List<PackageSubscriptionView> terms;
  final bool busy;
  final String id;
  final Widget? footer;

  @override
  State<MembershipPackagePanelTermHistory> createState() => _TermHistoryState();
}

class _TermHistoryState extends State<MembershipPackagePanelTermHistory> {
  static const _preview = 3;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final shown = _all ? widget.terms : widget.terms.take(_preview).toList();
    final rows = <Widget>[
      for (final item in shown)
        MembershipPackagePanelTermRow(
          item: item,
          onTap: () =>
              membershipPackagePanelShowTerm(context, item, busy: widget.busy, id: widget.id),
        ),
      if (widget.terms.length > _preview)
        TextButton(
          onPressed: () => setState(() => _all = !_all),
          child: Text(_all ? 'Thu gọn' : 'Xem tất cả ${widget.terms.length} kỳ'),
        ),
    ];
    final termsCard = rows.isEmpty
        ? null
        : DecoratedBox(
            decoration: BoxDecoration(color: AppColors.card, borderRadius: AppRadius.xl),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: AppRadius.xl,
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < rows.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: AppColors.border),
                    rows[i],
                  ],
                ],
              ),
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?termsCard,
        if (termsCard != null && widget.footer != null) const SizedBox(height: 12),
        ?widget.footer,
      ],
    );
  }
}
