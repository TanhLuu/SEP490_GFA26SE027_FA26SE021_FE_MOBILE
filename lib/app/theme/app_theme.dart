import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Light theme assembled from the BizConnect tokens: navy on a soft cool-white ground, generous
/// radii, quiet shadows and a soft fade-and-slide page transition. Dark mode is out of scope.
abstract final class AppTheme {
  /// Buttons take only the room they need; lists still stretch them to the screen width. A
  /// full-width minimum would demand infinite width inside a Row.
  static const _buttonMinimum = Size(AppSpacing.minTouchTarget, 52);
  static const _buttonPadding = EdgeInsets.symmetric(horizontal: 20);
  static const _buttonShape = RoundedRectangleBorder(borderRadius: AppRadius.lg);

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: AppColors.primaryContainer,
      onPrimaryContainer: AppColors.primaryDeep,
      secondary: AppColors.link,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      surfaceContainerLowest: AppColors.surface,
      surfaceContainerLow: AppColors.scaffold,
      surfaceContainer: AppColors.subtle,
      surfaceContainerHigh: AppColors.subtle,
      outline: AppColors.borderStrong,
      outlineVariant: AppColors.border,
      error: AppColors.danger,
    );
    const inputBorder = OutlineInputBorder(
      borderRadius: AppRadius.lg,
      borderSide: BorderSide(color: AppColors.borderStrong),
    );
    const textTheme = TextTheme(
      displaySmall: AppTypography.display,
      headlineMedium: AppTypography.display,
      headlineSmall: AppTypography.titleLarge,
      titleLarge: AppTypography.titleMedium,
      titleMedium: AppTypography.titleSmall,
      titleSmall: AppTypography.bodySemiBold,
      bodyLarge: AppTypography.bodyLarge,
      bodyMedium: AppTypography.bodyMedium,
      bodySmall: AppTypography.caption,
      labelLarge: AppTypography.button,
      labelMedium: AppTypography.label,
      labelSmall: AppTypography.caption,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTypography.family,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.scaffold,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeSlidePageTransitionsBuilder(),
          TargetPlatform.iOS: FadeSlidePageTransitionsBuilder(),
          TargetPlatform.windows: FadeSlidePageTransitionsBuilder(),
          TargetPlatform.linux: FadeSlidePageTransitionsBuilder(),
          TargetPlatform.macOS: FadeSlidePageTransitionsBuilder(),
        },
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.scaffold,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: AppSpacing.s4,
        toolbarHeight: 60,
        titleTextStyle: AppTypography.titleMedium,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        hintStyle: AppTypography.bodyLarge.copyWith(color: AppColors.textPlaceholder),
        labelStyle: AppTypography.bodyLarge.copyWith(color: AppColors.textSecondary),
        floatingLabelStyle: AppTypography.bodyMedium.copyWith(
          color: AppColors.link,
          fontWeight: FontWeight.w600,
        ),
        helperStyle: AppTypography.caption,
        errorStyle: AppTypography.caption.copyWith(color: AppColors.dangerAction),
        errorMaxLines: 3,
        helperMaxLines: 3,
        prefixIconColor: AppColors.textMuted,
        suffixIconColor: AppColors.textMuted,
        border: inputBorder,
        enabledBorder: inputBorder,
        disabledBorder: inputBorder.copyWith(borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.link, width: 1.6),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.dangerAction),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.dangerAction, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: _buttonMinimum,
          padding: _buttonPadding,
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          disabledBackgroundColor: AppColors.secondary,
          disabledForegroundColor: AppColors.textPlaceholder,
          textStyle: AppTypography.button,
          shape: _buttonShape,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: _buttonMinimum,
          padding: _buttonPadding,
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          disabledForegroundColor: AppColors.textPlaceholder,
          textStyle: AppTypography.button,
          side: const BorderSide(color: AppColors.borderStrong),
          shape: _buttonShape,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: _buttonMinimum,
          padding: _buttonPadding,
          backgroundColor: AppColors.secondary,
          foregroundColor: AppColors.textPrimary,
          textStyle: AppTypography.button,
          shape: _buttonShape,
          elevation: 0,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
          foregroundColor: AppColors.link,
          textStyle: AppTypography.button.copyWith(fontSize: 14),
          shape: _buttonShape,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(44, 44),
          foregroundColor: AppColors.textPrimary,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.only(bottom: AppSpacing.s3),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.xl,
          side: BorderSide(color: AppColors.border),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.s4),
        minVerticalPadding: AppSpacing.s3,
        iconColor: AppColors.primaryDeep,
        titleTextStyle: AppTypography.bodySemiBold,
        subtitleTextStyle: AppTypography.caption,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.lg),
      ),
      expansionTileTheme: const ExpansionTileThemeData(
        shape: Border(),
        collapsedShape: Border(),
        iconColor: AppColors.textSecondary,
        collapsedIconColor: AppColors.textSecondary,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.primary,
        side: const BorderSide(color: AppColors.borderStrong),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.pill),
        labelStyle: AppTypography.bodySemiBold.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppColors.textStrong,
        ),
        secondaryLabelStyle: AppTypography.bodySemiBold.copyWith(
          fontSize: 13,
          color: AppColors.onPrimary,
        ),
        checkmarkColor: AppColors.onPrimary,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2, vertical: 6),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: AppColors.textPrimary,
        unselectedLabelColor: AppColors.textMuted,
        labelStyle: AppTypography.bodySemiBold,
        unselectedLabelStyle: AppTypography.bodySemiBold,
        indicatorColor: AppColors.primary,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: AppColors.border,
        tabAlignment: TabAlignment.start,
      ),
      dividerTheme: const DividerThemeData(color: Color(0xFFEEF1F6), space: 1, thickness: 1),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.xl),
        titleTextStyle: AppTypography.titleMedium,
        contentTextStyle: AppTypography.bodyMedium,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.borderStrong,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 10,
        shadowColor: Color(0x330E2347),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.xl),
        textStyle: AppTypography.bodySemiBold,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primary,
        contentTextStyle: AppTypography.bodyMedium.copyWith(color: AppColors.textInverse),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.primarySubtle,
        linearMinHeight: 3,
      ),
      checkboxTheme: CheckboxThemeData(
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(5))),
        side: const BorderSide(color: AppColors.borderStrong, width: 1.5),
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? AppColors.primary : null,
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? AppColors.primary : AppColors.borderStrong,
        ),
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? AppColors.primary : AppColors.secondary,
        ),
        thumbColor: const WidgetStatePropertyAll(AppColors.surface),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      badgeTheme: const BadgeThemeData(
        backgroundColor: AppColors.accent,
        textColor: AppColors.textPrimary,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.primarySubtle,
        indicatorShape: const RoundedRectangleBorder(borderRadius: AppRadius.pill),
        elevation: 0,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => AppTypography.caption.copyWith(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? AppColors.textPrimary
                : AppColors.textMuted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? AppColors.textPrimary
                : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

/// Page transition: the incoming page fades in while sliding a few percent from the right; the
/// page underneath eases back and dims slightly. Short and calm rather than a full-width push.
class FadeSlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const FadeSlidePageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 320);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 260);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final incoming = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final outgoing = CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0.82).animate(outgoing),
      child: SlideTransition(
        position: Tween(begin: Offset.zero, end: const Offset(-0.04, 0)).animate(outgoing),
        child: FadeTransition(
          opacity: incoming,
          child: SlideTransition(
            position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(incoming),
            child: child,
          ),
        ),
      ),
    );
  }
}
