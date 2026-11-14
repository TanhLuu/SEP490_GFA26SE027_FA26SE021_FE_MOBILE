import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import 'd_list.dart';

/// Pure logo/initials display. Loading and cache belong to the company feature.
class CompanyMark extends StatelessWidget {
  const CompanyMark({super.key, required this.name, this.bytes, this.size = 48});
  final String name;
  final Uint8List? bytes;
  final double size;
  @override
  Widget build(BuildContext context) {
    final image = bytes;
    if (image == null) return DInitials(name, size: size);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * .1),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
      child: ClipOval(
        child: Image.memory(
          image,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          cacheWidth: (size * 3).round(),
          errorBuilder: (_, _, _) => DInitials(name, size: size),
        ),
      ),
    );
  }
}
