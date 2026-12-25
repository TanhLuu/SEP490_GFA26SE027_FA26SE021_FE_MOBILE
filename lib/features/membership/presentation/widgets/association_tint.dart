import '../../../../core/bloc/load_bloc.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/d/d_initials.dart';
import '../bloc/association_color_bloc.dart';
import '../bloc/association_logo_bloc.dart';
import '../../domain/membership_repository.dart';

MembershipRepository? _source(BuildContext context) {
  try {
    return context.read<MembershipRepository>();
  } on ProviderNotFoundException {
    return null;
  }
}

Color? _brandColor(String? value) {
  final color = parseBrandColor(value);
  return color == null ? null : readableOnWhiteText(color);
}

/// `#RRGGBB` (or `RRGGBB`) to a color; null for anything else.
Color? parseBrandColor(String? value) {
  final hex = (value ?? '').trim().replaceFirst('#', '');
  if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)) return null;
  return Color(int.parse('FF$hex', radix: 16));
}

double _contrast(Color a, Color b) {
  final (first, second) = (a.computeLuminance() + .05, b.computeLuminance() + .05);
  return first > second ? first / second : second / first;
}

/// [color] with its lightness moved by [step] (same hue) until it reads at 4.5:1 or better
/// against what it is drawn with.
Color _shadeUntilReadable(Color color, double step, Color Function(Color color) against) {
  var hsl = HSLColor.fromColor(color);
  var result = color;
  final end = step < 0 ? 0.0 : 1.0;
  while (_contrast(result, against(result)) < 4.5 && hsl.lightness != end) {
    hsl = hsl.withLightness((hsl.lightness + step).clamp(0, 1));
    result = hsl.toColor();
  }
  return result;
}

/// The brand color darkened until white text on it reads.
Color readableOnWhiteText(Color color) =>
    _shadeUntilReadable(color, -.04, (_) => AppColors.onBrand);

/// Text and fill of a tag in the association's color. The brand color is picked to carry white
/// text, so as text it is lightened in dark appearance (and darkened a little on light).
({Color text, Color fill}) associationTagColors(Color brand) {
  Color fill(Color color) => color.withValues(alpha: .12);
  final text = _shadeUntilReadable(
    brand,
    AppColors.isDark ? .04 : -.04,
    (color) => Color.alphaBlend(fill(color), AppColors.card),
  );
  return (text: text, fill: fill(text));
}

/// Builds [builder] with the association's own color (from its branding in the database), or
/// ink while it loads or when the association has not set one.
class AssociationTint extends StatelessWidget {
  const AssociationTint({super.key, required this.tenantId, required this.builder});
  final String tenantId;
  final Widget Function(BuildContext context, Color color) builder;

  @override
  Widget build(BuildContext context) {
    final fallback = AppColors.inverse;
    if (tenantId.isEmpty) return builder(context, fallback);
    return BlocProvider(
      key: ValueKey(tenantId),
      create: (_) => AssociationColorBloc(_source(context), tenantId)..add(LoadRequested()),
      child: BlocBuilder<AssociationColorBloc, LoadState<String?>>(
        builder: (context, snapshot) => TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: _brandColor(snapshot.data) ?? fallback),
          duration: Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 220),
          builder: (context, color, _) => builder(context, color ?? fallback),
        ),
      ),
    );
  }
}

/// A [ColoredBox] in the association's own color.
class AssociationColoredBox extends StatelessWidget {
  const AssociationColoredBox({super.key, required this.tenantId, required this.child});
  final String tenantId;
  final Widget child;

  @override
  Widget build(BuildContext context) => AssociationTint(
    tenantId: tenantId,
    builder: (context, color) => ColoredBox(color: color, child: child),
  );
}

/// A [Material] in the association's own color, so ink splashes still show on it.
class AssociationMaterial extends StatelessWidget {
  const AssociationMaterial({
    super.key,
    required this.tenantId,
    required this.child,
    this.borderRadius,
    this.clipBehavior = Clip.none,
  });
  final String tenantId;
  final Widget child;
  final BorderRadiusGeometry? borderRadius;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) => AssociationTint(
    tenantId: tenantId,
    builder: (context, color) => Material(
      color: color,
      borderRadius: borderRadius,
      clipBehavior: clipBehavior,
      child: child,
    ),
  );
}

/// "HBBA" for a short name of up to four letters; otherwise [nameInitials].
String associationInitials(String name, [String shortName = '']) {
  final short = shortName.trim();
  if (short.isNotEmpty && short.length <= 4 && !short.contains(' ')) return short.toUpperCase();
  final paren = RegExp(r'\(([^)\s]{1,4})\)\s*$').firstMatch(name)?.group(1);
  if (paren != null) return paren.toUpperCase();
  return nameInitials(short.isNotEmpty ? short : name);
}

/// The association's mark: its own logo on white, or its initials on its color.
class AssociationMark extends StatelessWidget {
  const AssociationMark({
    super.key,
    required this.tenantId,
    required this.name,
    this.shortName = '',
    this.size = 44,
    this.onColor = false,
  });
  final String tenantId;
  final String name;
  final String shortName;
  final double size;

  /// Placed on the association's color (cards, headers): a faint white ring keeps it apart.
  final bool onColor;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * .27);
    // On the association's own color the initials sit on a translucent white square.
    Widget square(Widget child) => onColor
        ? DecoratedBox(
            decoration: BoxDecoration(color: AppColors.onBrandFill, borderRadius: radius),
            child: child,
          )
        : AssociationMaterial(tenantId: tenantId, borderRadius: radius, child: child);
    Widget initials() => square(
      SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                associationInitials(name, shortName),
                style: TextStyle(
                  fontSize: size * .32,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Widget logo(Uint8List bytes) => Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * .08),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: radius,
        border: Border.all(color: onColor ? AppColors.onBrandFillStrong : AppColors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * .18),
        child: Image.memory(bytes, fit: BoxFit.contain, gaplessPlayback: true),
      ),
    );
    final mark = Semantics(
      image: true,
      label: 'Biểu trưng $name',
      excludeSemantics: true,
      child: tenantId.isEmpty
          ? initials()
          : BlocProvider(
              key: ValueKey(tenantId),
              create: (_) => AssociationLogoBloc(_source(context), tenantId)..add(LoadRequested()),
              child: BlocBuilder<AssociationLogoBloc, LoadState<Uint8List?>>(
                builder: (context, snapshot) =>
                    snapshot.data == null ? initials() : logo(snapshot.data!),
              ),
            ),
    );
    return mark;
  }
}
