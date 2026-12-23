import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';

/// Search box shared by the directory and need lists (keyword sent to the Backend as-is).
class DiscoverySearchHeader extends StatefulWidget {
  const DiscoverySearchHeader({
    super.key,
    required this.onSearch,
    required this.label,
    this.text = '',
    this.autofocus = false,
  });
  final ValueChanged<String> onSearch;
  final String label;

  /// The keyword already searched: the list is rebuilt for every search and must keep it.
  final String text;
  final bool autofocus;

  @override
  State<DiscoverySearchHeader> createState() => _SearchHeaderState();
}

class _SearchHeaderState extends State<DiscoverySearchHeader> {
  late final _controller = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s3),
    child: TextField(
      controller: _controller,
      autofocus: widget.autofocus,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        labelText: widget.label,
        floatingLabelBehavior: FloatingLabelBehavior.never,
        filled: true,
        fillColor: AppColors.subtle,
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppRadius.lg,
          borderSide: BorderSide.none,
        ),
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: IconButton(
          tooltip: 'Tìm',
          icon: const Icon(Icons.arrow_forward_rounded),
          onPressed: () => widget.onSearch(_controller.text),
        ),
      ),
      onSubmitted: widget.onSearch,
    ),
  );
}
