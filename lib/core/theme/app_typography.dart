import 'package:flutter/material.dart';

/// Dual-script typography system (B Nazanin for Persian, Inter/Sans fallback for English)
/// aligned with Figcraft Page 2 TypeRamp.
abstract final class AppTypography {
  static const String persianFamily = 'BNazanin';
  static const String englishFamily = 'Inter';

  static TextTheme buildTextTheme({
    required bool isPersian,
    required Color primaryText,
    required Color secondaryText,
  }) {
    final family = isPersian ? persianFamily : englishFamily;
    final fallback = isPersian
        ? const ['Inter', 'Roboto', 'sans-serif']
        : const ['BNazanin', 'Roboto', 'sans-serif'];

    // B Nazanin runs slightly smaller visually at identical point sizes,
    // so matching Figcraft's 28-32 / 20-22 / 18 / 15 / 14 / 12-14 / 11 / 10 scale
    // keeps Persian crisp and legible without overflow.
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: family,
        fontFamilyFallback: fallback,
        fontSize: isPersian ? 30 : 28,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: primaryText,
      ),
      headlineMedium: TextStyle(
        fontFamily: family,
        fontFamilyFallback: fallback,
        fontSize: isPersian ? 22 : 20,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: primaryText,
      ),
      titleLarge: TextStyle(
        fontFamily: family,
        fontFamilyFallback: fallback,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.35,
        color: primaryText,
      ),
      titleMedium: TextStyle(
        fontFamily: family,
        fontFamilyFallback: fallback,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.4,
        color: primaryText,
      ),
      bodyLarge: TextStyle(
        fontFamily: family,
        fontFamilyFallback: fallback,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.45,
        color: primaryText,
      ),
      bodyMedium: TextStyle(
        fontFamily: family,
        fontFamilyFallback: fallback,
        fontSize: isPersian ? 14 : 13,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: secondaryText,
      ),
      labelLarge: TextStyle(
        fontFamily: family,
        fontFamilyFallback: fallback,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: primaryText,
      ),
      labelMedium: TextStyle(
        fontFamily: family,
        fontFamilyFallback: fallback,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: primaryText,
      ),
      bodySmall: TextStyle(
        fontFamily: family,
        fontFamilyFallback: fallback,
        fontSize: 11,
        fontWeight: FontWeight.w400,
        height: 1.3,
        color: secondaryText,
      ),
      labelSmall: TextStyle(
        fontFamily: family,
        fontFamilyFallback: fallback,
        fontSize: 10,
        fontWeight: FontWeight.w500,
        height: 1.2,
        color: secondaryText,
      ),
    );
  }
}
