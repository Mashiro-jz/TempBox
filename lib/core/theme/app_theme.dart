// lib/core/theme/app_theme.dart
import 'app_palette.dart';
import 'package:material_ui/material_ui.dart';

class AppTheme {
  static final ThemeData lightTheme = _build(
    ColorScheme.light(
      primary: AppPalette.primary.main,
      onPrimary: Colors.white,
      primaryContainer: AppPalette.light.primaryContainer,
      onPrimaryContainer: AppPalette.light.onPrimaryContainer,
      secondary: AppPalette.primary.secondary,
      surface: AppPalette.light.surface,
      onSurface: AppPalette.light.onSurface,
      onSurfaceVariant: AppPalette.light.onSurfaceVariant,
      surfaceContainerHighest: AppPalette.light.surfaceVariant,
      outline: AppPalette.light.outline,
      outlineVariant: AppPalette.light.outline,
      error: AppPalette.semantic.error,
    ),
    background: AppPalette.light.background,
  );

  static final ThemeData darkTheme = _build(
    ColorScheme.dark(
      primary: AppPalette.primary.main,
      onPrimary: Colors.white,
      primaryContainer: AppPalette.dark.primaryContainer,
      onPrimaryContainer: AppPalette.dark.onPrimaryContainer,
      secondary: AppPalette.primary.secondary,
      surface: AppPalette.dark.surface,
      onSurface: AppPalette.dark.onSurface,
      onSurfaceVariant: AppPalette.dark.onSurfaceVariant,
      surfaceContainerHighest: AppPalette.dark.surfaceVariant,
      outline: AppPalette.dark.outline,
      outlineVariant: AppPalette.dark.outline,
      error: AppPalette.semantic.error,
    ),
    background: AppPalette.dark.background,
  );

  static ThemeData _build(ColorScheme scheme, {required Color background}) {
    final base = ThemeData(brightness: scheme.brightness);
    final textTheme = base.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      primaryColor: scheme.primary,
      scaffoldBackgroundColor: background,
      cardColor: scheme.surface,
      dividerColor: scheme.outline,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: scheme.outline),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outline,
        thickness: 1,
        space: 1,
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.onSurface,
        contentTextStyle: TextStyle(color: scheme.surface),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: scheme.onSurface,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: TextStyle(color: scheme.surface, fontSize: 12),
      ),
    );
  }
}
