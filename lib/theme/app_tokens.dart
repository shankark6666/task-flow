import 'package:flutter/material.dart';

/// The raw palette. Nothing outside `app_colors.dart` should reference these
/// directly — semantic names are what the app builds against, so a colour can
/// be retuned in one place without hunting for hex codes in widgets.
class AppTokens {
  const AppTokens._();

  // ── Brand ─────────────────────────────────────────────────────────────────
  static const primary = Color(0xFF4C5FD5);
  static const primaryPressed = Color(0xFF3A4BB8);
  static const primaryDisabled = Color(0xFFC9CFF2);
  static const primaryTint = Color(0xFFEEF0FC);

  // ── Neutral ramp ──────────────────────────────────────────────────────────
  static const canvas = Color(0xFFFFFFFF);
  static const surfaceSoft = Color(0xFFF7F8FA);
  static const surfaceStrong = Color(0xFFEFF1F5);
  static const hairlineSoft = Color(0xFFEDEFF3);
  static const hairline = Color(0xFFDDE1E8);
  static const borderStrong = Color(0xFFBFC5D0);
  static const mutedSoft = Color(0xFF9AA1AE);
  static const muted = Color(0xFF697080);
  static const body = Color(0xFF3D4453);
  static const ink = Color(0xFF1B2030);

  // ── Dark neutrals ─────────────────────────────────────────────────────────
  static const darkCanvas = Color(0xFF0E1119);
  static const darkSurface = Color(0xFF141926);
  static const darkSurfaceRaised = Color(0xFF1B2130);
  static const darkHairline = Color(0xFF2A3143);
  static const darkInk = Color(0xFFF3F5F9);
  static const darkBody = Color(0xFFC3C8D4);
  static const darkMuted = Color(0xFF8A91A0);
  static const darkPrimary = Color(0xFF8C99EE);
  static const darkPrimaryContainer = Color(0xFF232B57);

  // ── Status ────────────────────────────────────────────────────────────────
  static const success = Color(0xFF16A34A);
  static const successTint = Color(0xFFEAF7EF);
  static const onSuccessTint = Color(0xFF14532D);
  static const warning = Color(0xFFD97706);
  static const warningTint = Color(0xFFFDF3E4);
  static const onWarningTint = Color(0xFF7C3B06);
  static const danger = Color(0xFFDC2626);
  static const dangerTint = Color(0xFFFDECEC);
  static const onDangerTint = Color(0xFF7F1D1D);
  static const info = Color(0xFF2563EB);
  static const infoTint = Color(0xFFEAF1FE);
  static const onInfoTint = Color(0xFF1E3A8A);
  static const neutralTint = Color(0xFFEFF1F5);
  static const onNeutralTint = Color(0xFF3D4453);

  static const darkSuccess = Color(0xFF4ADE80);
  static const darkSuccessTint = Color(0xFF0C2C1A);
  static const darkWarning = Color(0xFFFBBF24);
  static const darkWarningTint = Color(0xFF33240A);
  static const darkDanger = Color(0xFFF87171);
  static const darkDangerTint = Color(0xFF3A1414);
  static const darkInfo = Color(0xFF60A5FA);
  static const darkInfoTint = Color(0xFF10203F);
  static const darkNeutralTint = Color(0xFF232A3A);
}
