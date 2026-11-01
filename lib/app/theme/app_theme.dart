import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Theme assembled from the BizConnect tokens: cobalt on a cool paper ground (or deep ink in dark
/// mode), generous radii, quiet shadows and a soft fade-and-slide page transition.
abstract final class AppTheme {
  /// Buttons take only the room they need; lists still stretch them to the screen width. A
  /// full-width minimum would demand infinite width inside a Row.
  static const _buttonMinimum = Size(AppSpacing.minTouchTarget, 48);
  static const _buttonPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 12);
  static const _buttonShape = RoundedRectangleBorder(borderRadius: AppRadius.lg);

  static ThemeData light() => forBrightness(Brightness.light);

  /// Switches [AppColors] to the palette of [brightness] and builds the matching theme.
  static ThemeData forBrightness(Brightness brightness) {
    AppColors.use(brightness);
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: AppColors.primaryContainer,
      onPrimaryContainer: AppColors.primaryDeep,
      secondary: AppColors.link,
      secondaryContainer: AppColors.secondary,
      onSecondaryContainer: AppColors.textPrimary,
      tertiary: AppColors.accentStrong,
      tertiaryContainer: AppColors.accentSurface,
      onTertiaryContainer: AppColors.accentStrong,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      surfaceContainerLowest: AppColors.surface,
      surfaceContainerLow: AppColors.scaffold,
      surfaceContainer: AppColors.subtle,
      surfaceContainerHigh: AppColors.subtle,
      outline: AppColors.borderStrong,
      outlineVariant: AppColors.border,
      error: AppColors.dangerAction,
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: AppRadius.lg,
      borderSide: BorderSide(color: AppColors.borderStrong),
    );
    final textTheme = TextTheme(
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
      brightness: brightness,
      fontFamily: AppTypography.family,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.scaffold,
      textTheme: textTheme,
      splashFactory: InkRipple.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeSlidePageTransitionsBuilder(),
          TargetPlatform.iOS: FadeSlidePageTransitionsBuilder(),
          TargetPlatform.windows: FadeSlidePageTransitionsBuilder(),
          TargetPlatform.linux: FadeSlidePageTransitionsBuilder(),
          TargetPlatform.macOS: FadeSlidePageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.scaffold,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: AppSpacing.s4,
        toolbarHeight: 56,
        titleTextStyle: AppTypography.screenTitle.copyWith(fontSize: 22),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
        disabledBorder: inputBorder.copyWith(borderSide: BorderSide(color: AppColors.border)),
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: AppColors.link, width: 1.6),
        ),
        errorBorder: inputBorder.copyWith(borderSide: BorderSide(color: AppColors.dangerAction)),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: AppColors.dangerAction, width: 1.6),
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
          backgroundColor: Colors.transparent,
          foregroundColor: AppColors.textPrimary,
          disabledForegroundColor: AppColors.textPlaceholder,
          textStyle: AppTypography.button,
          side: BorderSide(color: AppColors.borderStrong),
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
          minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.minTouchTarget),
          foregroundColor: AppColors.textPrimary,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 1,
        highlightElevation: 2,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
        extendedTextStyle: AppTypography.button.copyWith(fontWeight: FontWeight.w700),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: AppColors.cardShadowSoft.color,
        margin: const EdgeInsets.only(bottom: AppSpacing.s3),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.xl,
          side: BorderSide(color: AppColors.border),
        ),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
        minVerticalPadding: AppSpacing.s3,
        iconColor: AppColors.primaryDeep,
        titleTextStyle: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w500),
        subtitleTextStyle: AppTypography.caption,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        tilePadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
        childrenPadding: const EdgeInsets.only(bottom: 16),
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: AppColors.textSecondary,
        collapsedIconColor: AppColors.textSecondary,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.primary,
        side: BorderSide(color: AppColors.borderStrong),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.md),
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
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2, vertical: 8),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.textPrimary,
        unselectedLabelColor: AppColors.textMuted,
        labelStyle: AppTypography.bodySemiBold,
        unselectedLabelStyle: AppTypography.bodySemiBold,
        indicatorColor: AppColors.accent,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: AppColors.border,
      ),
      dividerTheme: DividerThemeData(color: AppColors.border, space: 1, thickness: 1),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          textStyle: WidgetStatePropertyAll(AppTypography.button.copyWith(fontSize: 14)),
          side: WidgetStatePropertyAll(BorderSide(color: AppColors.border)),
          shape: const WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: AppRadius.md)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? AppColors.primary : AppColors.surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.onPrimary
                : AppColors.textSecondary,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.xl),
        titleTextStyle: AppTypography.titleLarge,
        contentTextStyle: AppTypography.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.borderStrong,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        shadowColor: AppColors.palette.shadow.withValues(alpha: 0.2),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.xl),
        textStyle: AppTypography.bodySemiBold,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.inverse,
        contentTextStyle: AppTypography.bodyMedium.copyWith(color: AppColors.textInverse),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.primarySubtle,
        linearMinHeight: 3,
      ),
      checkboxTheme: CheckboxThemeData(
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(5))),
        side: BorderSide(color: AppColors.borderStrong, width: 1.5),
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
        thumbColor: WidgetStatePropertyAll(AppColors.surface),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      badgeTheme: BadgeThemeData(backgroundColor: AppColors.accent, textColor: AppColors.onAccent),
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
            fontSize: 12,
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
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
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
