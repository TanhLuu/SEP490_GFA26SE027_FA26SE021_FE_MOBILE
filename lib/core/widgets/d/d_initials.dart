import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

import '../../../app/theme/app_typography.dart';

/// Avatar letters of a person, a company or an association, as on the web: the first letters of
/// the last two words, or the first two letters of a single word (usually an acronym).
String nameInitials(String name) {
  final words = name
      .replaceAll(RegExp(r'\[[^\]]*\]'), '')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty && RegExp(r'[A-Za-zÀ-ỹ0-9]').hasMatch(w.characters.first))
      .toList();
  if (words.isEmpty) return '?';
  if (words.length == 1) return words.single.characters.take(2).toString().toUpperCase();
  return (words[words.length - 2].characters.first + words.last.characters.first).toUpperCase();
}

/// A company's first letters in a soft green circle.
class DInitials extends StatelessWidget {
  const DInitials(this.name, {super.key, this.size = 44});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: AppColors.primarySubtle, shape: BoxShape.circle),
      child: Text(
        nameInitials(name),
        style: AppTypography.bodySemiBold.copyWith(
          fontSize: size * .34,
          color: AppColors.primaryDeep,
        ),
      ),
    );
  }
}
