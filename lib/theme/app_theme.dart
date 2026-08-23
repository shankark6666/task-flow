import 'package:flutter/material.dart';

import 'package:task_flow/theme/app_colors.dart';

/// Type scale. One ladder for the whole app — a screen that needs a size not
/// on this list is usually a screen with a hierarchy problem.
class AppText {
  const AppText._();

  static const TextTheme textTheme = TextTheme(
    displaySmall:
        TextStyle(fontSize: 32, height: 1.19, fontWeight: FontWeight.w700, letterSpacing: -0.5),
    headlineMedium:
        TextStyle(fontSize: 24, height: 1.25, fontWeight: FontWeight.w700, letterSpacing: -0.4),
    headlineSmall:
        TextStyle(fontSize: 20, height: 1.3, fontWeight: FontWeight.w600, letterSpacing: -0.2),
    titleLarge: TextStyle(fontSize: 18, height: 1.33, fontWeight: FontWeight.w600),
    titleMedium: TextStyle(fontSize: 16, height: 1.375, fontWeight: FontWeight.w600),
    titleSmall: TextStyle(fontSize: 14, height: 1.43, fontWeight: FontWeight.w600),
    bodyLarge: TextStyle(fontSize: 16, height: 1.5, fontWeight: FontWeight.w400),
    bodyMedium: TextStyle(fontSize: 14, height: 1.43, fontWeight: FontWeight.w400),
    bodySmall: TextStyle(fontSize: 12, height: 1.33, fontWeight: FontWeight.w400),
    labelLarge: TextStyle(fontSize: 14, height: 1.29, fontWeight: FontWeight.w600),
    labelMedium: TextStyle(fontSize: 12, height: 1.33, fontWeight: FontWeight.w600),
    labelSmall: TextStyle(fontSize: 11, height: 1.27, fontWeight: FontWeight.w600, letterSpacing: 0.3),
  );
}

/// Every gap in the app is one of these.
class Spacing {
  const Spacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double base = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

/// Corner radii. Nothing interactive has a hard corner.
class Radii {
  const Radii._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 18;
  static const double pill = 999;
}

/// Breakpoints. The app is phone-first; the wide layouts are the same widgets
/// given more columns, never a separate screen.
class Breakpoints {
  const Breakpoints._();

  static const double tablet = 720;
  static const double desktop = 1080;

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= tablet;
}

class AppTheme {
  const AppTheme._();

  static ThemeData get light => _build(appLightScheme);
  static ThemeData get dark => _build(appDarkScheme);

  static ThemeData _build(ColorScheme scheme) {
    final isLight = scheme.brightness == Brightness.light;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          isLight ? AppColors.surfaceSoft : AppColors.inkCanvas,
      textTheme: AppText.textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: isLight ? AppColors.canvas : AppColors.inkSurface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppText.textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
        ),
        shape: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      // One elevation tier: a card is a bordered panel, or it is a dialog.
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          side: BorderSide(color: scheme.outline),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.sm),
          ),
          textStyle: AppText.textTheme.labelLarge?.copyWith(fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.sm),
          ),
          side: BorderSide(color: scheme.outline),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: AppText.textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isLight ? AppColors.canvas : AppColors.inkSurfaceRaised,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Spacing.base,
          vertical: Spacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.sm),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.sm),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.sm),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        labelStyle: AppText.textTheme.labelMedium,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isLight ? AppColors.canvas : AppColors.inkSurface,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
        labelTextStyle: WidgetStatePropertyAll(AppText.textTheme.labelSmall),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.sm),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: Spacing.base),
      ),
    );
  }
}
