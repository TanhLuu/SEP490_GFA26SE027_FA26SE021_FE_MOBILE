import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../../app/widgets/header_frame.dart';
import 'auth_backdrop.dart';
import 'd_list.dart' show dLargeTitleBar;

/// Keyboard-safe, safe-area-aware single-column form screen (design D): secondary screens use the
/// standard shell-matched header without repeating the title in the body; signed-out auth screens
/// keep the backdrop and large title.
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

  /// When set, the header shows the standard back button and title (secondary screens).
  final String? appBarTitle;

  /// Pages before sign-in (two-step code, email check): drifting backdrop and light/dark switch.
  final bool signedOut;

  @override
  Widget build(BuildContext context) {
    final useStandardHeader = !signedOut && appBarTitle != null;
    final canPop = appBarTitle != null || Navigator.of(context).canPop();
    final background = AppColors.isDark ? AppColors.scaffold : AppColors.surface;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppColors.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: background,
        appBar: useStandardHeader ? dLargeTitleBar(appBarTitle!) : null,
        body: _backdrop(
          SafeArea(
            top: !useStandardHeader,
            bottom: false,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  20,
                  useStandardHeader ? AppSpacing.s2 : AppSpacing.s2,
                  20,
                  MediaQuery.paddingOf(context).bottom + AppSpacing.s6,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: AppSpacing.maxFormWidth),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!useStandardHeader) ...[
                          SizedBox(
                            height: 48,
                            child: Row(
                              children: [
                                if (canPop) const HeaderFrame(child: BackButton()),
                                if (signedOut) ...[
                                  const Spacer(),
                                  HeaderFrame(
                                    child: AppearanceToggle(color: AppColors.textPrimary),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s4),
                          Semantics(
                            header: true,
                            child: Text(title, style: AppTypography.brandTitle),
                          ),
                        ],
                        if (subtitle != null) ...[
                          if (!useStandardHeader) const SizedBox(height: AppSpacing.s2),
                          Text(subtitle!, style: AppTypography.bodyMedium),
                        ],
                        const SizedBox(height: AppSpacing.s5),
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
