import 'input_decoration_theme.dart';
export 'fade_slide_page_transitions_builder.dart';
import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_typography.dart';
import 'fade_slide_page_transitions_builder.dart';

/// Theme assembled from the BizConnect tokens: green actions, white sheets on a sage page,
/// capsule buttons, flat cards outlined by hairlines and a soft fade-and-slide page transition.
abstract final class AppTheme {
  /// Buttons take only the room they need; lists still stretch them to the screen width. A
  /// full-width minimum would demand infinite width inside a Row.
  static const _buttonMinimum = Size(AppSpacing.minTouchTarget, 52);
  static const _buttonPadding = EdgeInsets.symmetric(horizontal: 20);

  /// Primary and secondary buttons are capsules, as on iOS.
  static const _buttonShape = StadiumBorder();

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
    // Fields are white with a hairline on the sage page; the focused one gets the green outline.
    final inputBorder = OutlineInputBorder(
      borderRadius: AppRadius.lg,
      borderSide: AppColors.isDark ? BorderSide.none : BorderSide(color: AppColors.border),
    );
    final textTheme = AppTypography.materialTextTheme();

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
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
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.scaffold,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: AppSpacing.s4,
        toolbarHeight: 48,
        iconTheme: IconThemeData(color: AppColors.textPrimary, size: 20),
        actionsIconTheme: IconThemeData(color: AppColors.textPrimary, size: 20),
        titleTextStyle: AppTypography.screenTitle,
      ),
      inputDecorationTheme: createInputDecorationTheme(inputBorder),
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
          side: BorderSide(color: AppColors.border),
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
          textStyle: AppTypography.button.copyWith(fontSize: 15),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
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
        elevation: 2,
        highlightElevation: 3,
        shape: const StadiumBorder(),
        extendedTextStyle: AppTypography.button.copyWith(fontWeight: FontWeight.w700),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
        margin: const EdgeInsets.only(bottom: AppSpacing.s3),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.xl,
          side: BorderSide(color: AppColors.cardBorder),
        ),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
        minVerticalPadding: AppSpacing.s3,
        iconColor: AppColors.textSecondary,
        titleTextStyle: AppTypography.bodySemiBold,
        subtitleTextStyle: AppTypography.caption,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: AppColors.textSecondary,
        collapsedIconColor: AppColors.textSecondary,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.primary,
        side: BorderSide(color: AppColors.border),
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
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.pickInk,
        unselectedLabelColor: AppColors.textMuted,
        labelStyle: AppTypography.bodySemiBold,
        unselectedLabelStyle: AppTypography.bodySemiBold,
        indicatorColor: AppColors.primary,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: AppColors.border,
        tabAlignment: TabAlignment.start,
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
        clipBehavior: Clip.antiAlias,
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.xl),
        titleTextStyle: AppTypography.titleMedium,
        contentTextStyle: AppTypography.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        clipBehavior: Clip.antiAlias,
        // Sheets carry the page's sage, so the white blocks inside them stand out as on a page.
        backgroundColor: AppColors.isDark ? AppColors.surface : AppColors.scaffold,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.borderStrong,
        modalBarrierColor: AppColors.isDark
            ? Colors.black.withValues(alpha: .32)
            : const Color(0xFF142820).withValues(alpha: .24),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: AppColors.palette.shadow.withValues(alpha: 0.16),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
        textStyle: AppTypography.bodySemiBold,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.isDark ? AppColors.inverse : AppColors.textStrong,
        contentTextStyle: AppTypography.bodyMedium.copyWith(color: AppColors.textInverse),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.border,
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
      badgeTheme: BadgeThemeData(
        backgroundColor: AppColors.danger,
        textColor: AppColors.textInverse,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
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
