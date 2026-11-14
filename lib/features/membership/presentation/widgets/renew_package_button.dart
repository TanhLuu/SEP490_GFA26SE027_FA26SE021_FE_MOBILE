import 'package:flutter/material.dart';

class MembershipPackagePanelPackagePanelContent extends StatelessWidget {
  const MembershipPackagePanelPackagePanelContent({
    super.key,
    required this.busy,
    required this.onRenew,
  });
  final bool busy;
  final VoidCallback onRenew;
  @override
  Widget build(BuildContext context) =>
      FilledButton(onPressed: busy ? null : onRenew, child: const Text('Gia hạn gói hiện tại'));
}
