import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

import '../../../app/theme/app_typography.dart';

/// A company's first letters in a soft green circle.
class DInitials extends StatelessWidget {
  const DInitials(this.name, {super.key, this.size = 44});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final words = name
        .replaceAll(RegExp(r'\[[^\]]*\]'), '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && RegExp(r'[A-Za-zÀ-ỹ0-9]').hasMatch(w.characters.first))
        .toList();
    final letters = words.isEmpty
        ? '?'
        : words.length == 1
        ? words.first.characters.first.toUpperCase()
        : (words[words.length - 2].characters.first + words.last.characters.first).toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: AppColors.primarySubtle, shape: BoxShape.circle),
      child: Text(
        letters,
        style: AppTypography.bodySemiBold.copyWith(
          fontSize: size * .34,
          color: AppColors.primaryDeep,
        ),
      ),
    );
  }
}
