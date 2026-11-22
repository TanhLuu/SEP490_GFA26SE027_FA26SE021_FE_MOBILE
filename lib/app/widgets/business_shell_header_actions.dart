import 'package:flutter/material.dart';

/// 44px rounded frame for header icon buttons; [onDark] for the navy hero.
class BusinessShellHeaderActions extends StatelessWidget {
  const BusinessShellHeaderActions({super.key, required this.actions});
  final List<Widget> actions;
  VoidCallback? callback(Widget widget) =>
      widget is IconButton ? widget.onPressed : (widget as ButtonStyleButton).onPressed;
  String label(Widget widget) {
    if (widget is IconButton) return widget.tooltip ?? 'Thao tác';
    final child = (widget as ButtonStyleButton).child;
    return child is Text ? child.data ?? child.semanticsLabel ?? 'Thao tác' : 'Thao tác';
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<int>(
    clipBehavior: Clip.antiAlias,
    padding: EdgeInsets.zero,
    iconSize: 20,
    tooltip: 'Thao tác trang',
    icon: const Icon(Icons.more_horiz),
    onSelected: (index) => callback(actions[index])?.call(),
    itemBuilder: (_) => [
      for (var i = 0; i < actions.length; i++)
        PopupMenuItem(
          value: i,
          enabled: callback(actions[i]) != null,
          child: Text(label(actions[i])),
        ),
    ],
  );
}
