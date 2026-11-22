import 'package:flutter/material.dart';

/// Status shown as text inside a chip, so meaning never depends on color alone.
class StatusChip extends StatelessWidget {
  const StatusChip(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Chip(label: Text(label), visualDensity: VisualDensity.compact),
  );
}
