import 'package:flutter/material.dart';

import 'package:task_flow/theme/app_tokens.dart';

/// Semantic colours, plus the two [ColorScheme]s.
///
/// The schemes are written out rather than seeded: `ColorScheme.fromSeed`
/// invents thirty tones from one colour, and the greys it picks are not the
/// ones the rest of the app uses. Status colours are a separate family from the
/// accent on purpose — a task's priority must not read as a call to action.
class AppColors {
  const AppColors._();

  static const primary = AppTokens.primary;
  static const primaryPressed = AppTokens.primaryPressed;
  static const primaryTint = AppTokens.primaryTint;

  static const canvas = AppTokens.canvas;
  static const surfaceSoft = AppTokens.surfaceSoft;
  static const surfaceStrong = AppTokens.surfaceStrong;
  static const hairline = AppTokens.hairline;
  static const hairlineSoft = AppTokens.hairlineSoft;
  static const muted = AppTokens.muted;
  static const mutedSoft = AppTokens.mutedSoft;
  static const body = AppTokens.body;
  static const ink = AppTokens.ink;

  static const inkCanvas = AppTokens.darkCanvas;
  static const inkSurface = AppTokens.darkSurface;
  static const inkSurfaceRaised = AppTokens.darkSurfaceRaised;
  static const inkHairline = AppTokens.darkHairline;
  static const inkOn = AppTokens.darkInk;
  static const inkOnMuted = AppTokens.darkMuted;

  static const success = AppTokens.success;
  static const warning = AppTokens.warning;
  static const danger = AppTokens.danger;
  static const info = AppTokens.info;
}

/// A status or priority swatch: the tint behind a chip and the ink on top of
/// it, resolved for the current brightness.
class StatusPalette {
  final Color accent;
  final Color tint;
  final Color onTint;

  const StatusPalette({
    required this.accent,
    required this.tint,
    required this.onTint,
  });

  static StatusPalette of(Brightness brightness, StatusTone tone) {
    final dark = brightness == Brightness.dark;
    return switch (tone) {
      StatusTone.neutral => StatusPalette(
          accent: dark ? AppTokens.darkMuted : AppTokens.muted,
          tint: dark ? AppTokens.darkNeutralTint : AppTokens.neutralTint,
          onTint: dark ? AppTokens.darkInk : AppTokens.onNeutralTint,
        ),
      StatusTone.info => StatusPalette(
          accent: dark ? AppTokens.darkInfo : AppTokens.info,
          tint: dark ? AppTokens.darkInfoTint : AppTokens.infoTint,
          onTint: dark ? AppTokens.darkInfo : AppTokens.onInfoTint,
        ),
      StatusTone.warning => StatusPalette(
          accent: dark ? AppTokens.darkWarning : AppTokens.warning,
          tint: dark ? AppTokens.darkWarningTint : AppTokens.warningTint,
          onTint: dark ? AppTokens.darkWarning : AppTokens.onWarningTint,
        ),
      StatusTone.success => StatusPalette(
          accent: dark ? AppTokens.darkSuccess : AppTokens.success,
          tint: dark ? AppTokens.darkSuccessTint : AppTokens.successTint,
          onTint: dark ? AppTokens.darkSuccess : AppTokens.onSuccessTint,
        ),
      StatusTone.danger => StatusPalette(
          accent: dark ? AppTokens.darkDanger : AppTokens.danger,
          tint: dark ? AppTokens.darkDangerTint : AppTokens.dangerTint,
          onTint: dark ? AppTokens.darkDanger : AppTokens.onDangerTint,
        ),
    };
  }
}

enum StatusTone { neutral, info, warning, success, danger }

const appLightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: AppTokens.primary,
  onPrimary: Colors.white,
  primaryContainer: AppTokens.primaryTint,
  onPrimaryContainer: AppTokens.primaryPressed,
  secondary: AppTokens.body,
  onSecondary: Colors.white,
  secondaryContainer: AppTokens.surfaceStrong,
  onSecondaryContainer: AppTokens.ink,
  error: AppTokens.danger,
  onError: Colors.white,
  errorContainer: AppTokens.dangerTint,
  onErrorContainer: AppTokens.onDangerTint,
  surface: AppTokens.canvas,
  onSurface: AppTokens.ink,
  surfaceContainerHighest: AppTokens.surfaceSoft,
  onSurfaceVariant: AppTokens.muted,
  outline: AppTokens.hairline,
  outlineVariant: AppTokens.hairlineSoft,
  scrim: Colors.black,
);

const appDarkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: AppTokens.darkPrimary,
  onPrimary: AppTokens.darkCanvas,
  primaryContainer: AppTokens.darkPrimaryContainer,
  onPrimaryContainer: AppTokens.darkInk,
  secondary: AppTokens.darkBody,
  onSecondary: AppTokens.darkCanvas,
  secondaryContainer: AppTokens.darkSurfaceRaised,
  onSecondaryContainer: AppTokens.darkInk,
  error: AppTokens.darkDanger,
  onError: AppTokens.darkCanvas,
  errorContainer: AppTokens.darkDangerTint,
  onErrorContainer: AppTokens.darkDanger,
  surface: AppTokens.darkSurface,
  onSurface: AppTokens.darkInk,
  surfaceContainerHighest: AppTokens.darkSurfaceRaised,
  onSurfaceVariant: AppTokens.darkMuted,
  outline: AppTokens.darkHairline,
  outlineVariant: AppTokens.darkSurfaceRaised,
  scrim: Colors.black,
);
