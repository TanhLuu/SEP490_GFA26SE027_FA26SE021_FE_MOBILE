import 'package:flutter/material.dart';

class RenewPackageButton extends StatelessWidget {
  const RenewPackageButton({super.key, required this.busy, required this.onRenew});
  final bool busy;
  final VoidCallback onRenew;
  @override
  Widget build(BuildContext context) =>
      FilledButton(onPressed: busy ? null : onRenew, child: const Text('Gia hạn gói hiện tại'));
}
