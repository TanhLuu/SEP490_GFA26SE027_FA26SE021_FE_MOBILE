import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'auth_backdrop.dart';

/// Keyboard-safe, safe-area-aware single-column form screen (design D): a plain page with a back
/// button (and a small title on secondary screens), a large title, the form and the footer.
/// Content scrolls above the keyboard, tapping outside a field dismisses it, and width is capped
/// on tablets.
class FormScreen extends StatelessWidget {
  const FormScreen({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.footer,
    this.appBarTitle,
    this.signedOut = false,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;

  /// When set, the header shows a back button and this title (secondary screens).
  final String? appBarTitle;

  /// Pages before sign-in (two-step code, email check): drifting backdrop and light/dark switch.
  final bool signedOut;

  @override
  Widget build(BuildContext context) {
    final canPop = appBarTitle != null || Navigator.of(context).canPop();
    final background = AppColors.isDark ? AppColors.scaffold : AppColors.surface;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppColors.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: background,
        body: _backdrop(
          SafeArea(
            bottom: false,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  24,
                  AppSpacing.s2,
                  24,
                  MediaQuery.paddingOf(context).bottom + AppSpacing.s6,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: AppSpacing.maxFormWidth),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: AppSpacing.minTouchTarget,
                          child: Row(
                            children: [
                              if (canPop)
                                Transform.translate(
                                  offset: const Offset(-12, 0),
                                  child: BackButton(color: AppColors.textPrimary),
                                ),
                              if (appBarTitle != null)
                                Expanded(
                                  child: Text(
                                    appBarTitle!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.bodySemiBold.copyWith(fontSize: 16),
                                  ),
                                ),
                              if (signedOut) ...[
                                if (appBarTitle == null) const Spacer(),
                                const AppearanceToggle(),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s5),
                        Semantics(
                          header: true,
                          child: Text(title, style: AppTypography.brandTitle),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: AppSpacing.s2),
                          Text(subtitle!, style: AppTypography.bodyMedium),
                        ],
                        const SizedBox(height: AppSpacing.s6),
                        child,
                        if (footer != null) ...[const SizedBox(height: AppSpacing.s4), footer!],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _backdrop(Widget child) => signedOut ? AuthBackdrop(child: child) : child;
}
