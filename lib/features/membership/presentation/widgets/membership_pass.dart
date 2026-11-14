import 'package:flutter/material.dart';

import 'association_tint.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

/// Text on a membership card: white and a softer white, whatever the appearance.
const passInk = Color(0xFFFFFFFF);
const passMuted = Color(0xC7FFFFFF);

/// A membership as a colored card (design D): status on top, the association name, the [band]
/// facts, then the [stub] under a faint line. With [onTap] the whole card opens it.
class MembershipPass extends StatelessWidget {
  const MembershipPass({
    super.key,
    required this.associationName,
    required this.statusLabel,
    required this.active,
    this.band = const [],
    required this.stub,
    this.stubOnBrand = false,
    this.onTap,
    this.tenantId = '',
  });

  final String associationName;
  final String statusLabel;

  /// An active membership marks its status with a green dot.
  final bool active;

  /// Extra lines under the association name.
  final List<Widget> band;
  final Widget stub;

  /// Kept for callers; the stub always sits on the card color.
  final bool stubOnBrand;
  final VoidCallback? onTap;

  /// The association whose own color fills the card.
  final String tenantId;

  @override
  Widget build(BuildContext context) {
    final pass = DefaultTextStyle.merge(
      style: const TextStyle(color: passInk),
      child: IconTheme.merge(
        data: const IconThemeData(color: passInk),
        child: _MembershipPassContent(
          active: active,
          statusLabel: statusLabel,
          tenantId: tenantId,
          associationName: associationName,
          band: band,
          stub: stub,
          passMuted: passMuted,
          passInk: passInk,
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _PassEntrance(
        child: AssociationMaterial(
          tenantId: tenantId,
          borderRadius: AppRadius.xxl,
          clipBehavior: Clip.antiAlias,
          child: onTap == null
              ? pass
              : InkWell(onTap: onTap, splashColor: const Color(0x1FFFFFFF), child: pass),
        ),
      ),
    );
  }
}

class _MembershipPassContent extends StatelessWidget {
  const _MembershipPassContent({
    required this.active,
    required this.statusLabel,
    required this.tenantId,
    required this.associationName,
    required this.band,
    required this.stub,
    required this.passMuted,
    required this.passInk,
  });

  final bool active;
  final String statusLabel;
  final String tenantId;
  final String associationName;
  final List<Widget> band;
  final Widget stub;

  final Color passMuted;

  final Color passInk;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final active = this.active;
    final statusLabel = this.statusLabel;
    final tenantId = this.tenantId;
    final associationName = this.associationName;
    final band = this.band;
    final stub = this.stub;
    final passMuted = this.passMuted;
    final passInk = this.passInk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (active) ...[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF7FE0B8),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      statusLabel,
                      style: AppTypography.caption.copyWith(color: passMuted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  if (tenantId.isNotEmpty) ...[
                    AssociationMark(
                      tenantId: tenantId,
                      name: associationName,
                      size: 42,
                      onColor: true,
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(
                      associationName.isEmpty ? 'Hiệp hội' : associationName,
                      style: AppTypography.titleLarge.copyWith(
                        fontSize: 22,
                        height: 1.22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.3,
                        color: passInk,
                      ),
                    ),
                  ),
                ],
              ),
              ...band,
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0x26FFFFFF)),
        stub,
      ],
    );
  }
}

class _PassEntrance extends StatelessWidget {
  const _PassEntrance({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (_, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(offset: Offset(0, 10 * (1 - value)), child: child),
      ),
    );
  }
}

/// The next step on a membership card: a quiet line with an arrow, not a button.
class PassLink extends StatelessWidget {
  const PassLink({super.key, required this.label, this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodySemiBold.copyWith(fontSize: 14.5, color: passInk),
            ),
          ),
          const Icon(Icons.arrow_forward_rounded, size: 20, color: passInk),
        ],
      ),
    );
    return onTap == null
        ? row
        : InkWell(onTap: onTap, splashColor: const Color(0x1FFFFFFF), child: row);
  }
}

/// Facts side by side on the membership card ("Gói hội viên", "Hiệu lực đến").
class PassFacts extends StatelessWidget {
  const PassFacts(this.facts, {super.key});
  final List<(String label, String value)> facts;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s4),
    child: LayoutBuilder(
      builder: (context, bounds) {
        final stacked = bounds.maxWidth < 280 || MediaQuery.textScalerOf(context).scale(14) > 18;
        return Wrap(
          spacing: AppSpacing.s4,
          runSpacing: AppSpacing.s3,
          children: [
            for (final (label, value) in facts)
              SizedBox(
                width: stacked ? bounds.maxWidth : (bounds.maxWidth - AppSpacing.s4) / 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppTypography.caption.copyWith(color: passMuted)),
                    const SizedBox(height: AppSpacing.s1),
                    Text(
                      value,
                      style: AppTypography.bodySemiBold.copyWith(
                        color: passInk,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );
}
