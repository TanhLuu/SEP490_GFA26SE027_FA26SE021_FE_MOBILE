import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'brand_mark.dart';

/// Keyboard-safe, safe-area-aware single-column form screen: a navy brand header with an
/// optional back button, and the form in a white card lifted over it. Content scrolls above
/// the keyboard, tapping outside a field dismisses it, and width is capped on tablets.
class FormScreen extends StatelessWidget {
  const FormScreen({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.footer,
    this.appBarTitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;

  /// When set, the header shows a back button and this title (secondary screens).
  final String? appBarTitle;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final canPop = appBarTitle != null || Navigator.of(context).canPop();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.s6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: AppColors.heroGradient,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -90,
                          top: -90,
                          child: IgnorePointer(
                            child: Container(
                              width: 260,
                              height: 260,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(20, top + 10, 20, 64),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                height: 44,
                                child: Row(
                                  children: [
                                    if (canPop)
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: const BoxDecoration(
                                          color: Color(0x14FFFFFF),
                                          borderRadius: AppRadius.lg,
                                        ),
                                        child: BackButton(color: AppColors.textInverse),
                                      ),
                                    if (canPop && appBarTitle != null) const SizedBox(width: 12),
                                    if (appBarTitle != null)
                                      Expanded(
                                        child: Text(
                                          appBarTitle!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.bodySemiBold.copyWith(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textInverse,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (appBarTitle == null) ...[
                                const SizedBox(height: AppSpacing.s5),
                                const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: BrandMark(inverse: true),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: AppSpacing.maxFormWidth),
                    child: Transform.translate(
                      offset: const Offset(0, -40),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: const BorderRadius.all(Radius.circular(24)),
                                boxShadow: [
                                  AppColors.cardShadow,
                                  BoxShadow(
                                    color: AppColors.palette.shadow.withValues(alpha: .08),
                                    blurRadius: 32,
                                    offset: const Offset(0, 12),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Semantics(
                                      header: true,
                                      child: Text(title, style: AppTypography.brandTitle),
                                    ),
                                    if (subtitle != null) ...[
                                      const SizedBox(height: AppSpacing.s2),
                                      Text(subtitle!, style: AppTypography.bodyMedium),
                                    ],
                                    const SizedBox(height: AppSpacing.s5),
                                    child,
                                  ],
                                ),
                              ),
                            ),
                            if (footer != null) ...[const SizedBox(height: AppSpacing.s4), footer!],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
