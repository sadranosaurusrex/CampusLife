import 'package:flutter/material.dart';

/// Academic task/event badge styling matching CampusLife SemanticColor.
@immutable
class BadgePalette {
  const BadgePalette({
    required this.foreground,
    required this.background,
    required this.border,
  });

  final Color foreground;
  final Color background;
  final Color border;

  static BadgePalette lerp(BadgePalette a, BadgePalette b, double t) =>
      BadgePalette(
        foreground: Color.lerp(a.foreground, b.foreground, t)!,
        background: Color.lerp(a.background, b.background, t)!,
        border: Color.lerp(a.border, b.border, t)!,
      );
}

/// Custom ThemeExtension exposing Figcraft semantic & status tokens
/// beyond Material 3's default ColorScheme.
@immutable
class AppColorsExtension extends ThemeExtension<AppColorsExtension> {
  const AppColorsExtension({
    required this.success,
    required this.successContainer,
    required this.warning,
    required this.warningContainer,
    required this.disabled,
    required this.notStarted,
    required this.inProgress,
    required this.completed,
    required this.overdue,
    required this.extended,
  });

  final Color success;
  final Color successContainer;
  final Color warning;
  final Color warningContainer;
  final Color disabled;

  final BadgePalette notStarted;
  final BadgePalette inProgress;
  final BadgePalette completed;
  final BadgePalette overdue;
  final BadgePalette extended;

  static const light = AppColorsExtension(
    success: Color(0xFF16A34A),
    successContainer: Color(0xFFF0FDF4),
    warning: Color(0xFFD97706),
    warningContainer: Color(0xFFFFFBEB),
    disabled: Color(0xFF94A3B8),
    notStarted: BadgePalette(
      foreground: Color(0xFF475569),
      background: Color(0xFFF1F5F9),
      border: Color(0xFFCBD5E1),
    ),
    inProgress: BadgePalette(
      foreground: Color(0xFF1D4ED8),
      background: Color(0xFFEFF6FF),
      border: Color(0xFFBFDBFE),
    ),
    completed: BadgePalette(
      foreground: Color(0xFF15803D),
      background: Color(0xFFF0FDF4),
      border: Color(0xFFBBF7D0),
    ),
    overdue: BadgePalette(
      foreground: Color(0xFFB91C1C),
      background: Color(0xFFFEF2F2),
      border: Color(0xFFFECACA),
    ),
    extended: BadgePalette(
      foreground: Color(0xFFB45309),
      background: Color(0xFFFFFBEB),
      border: Color(0xFFFDE68A),
    ),
  );

  static const dark = AppColorsExtension(
    success: Color(0xFF4ADE80),
    successContainer: Color(0xFF14422A),
    warning: Color(0xFFFBBF24),
    warningContainer: Color(0xFF45260A),
    disabled: Color(0xFF64748B),
    notStarted: BadgePalette(
      foreground: Color(0xFFAAB6C5),
      background: Color(0xFF1B2330),
      border: Color(0xFF303B4C),
    ),
    inProgress: BadgePalette(
      foreground: Color(0xFF8AB4F8),
      background: Color(0xFF233B63),
      border: Color(0xFF3B82F6),
    ),
    completed: BadgePalette(
      foreground: Color(0xFF4ADE80),
      background: Color(0xFF14422A),
      border: Color(0xFF166534),
    ),
    overdue: BadgePalette(
      foreground: Color(0xFFF87171),
      background: Color(0xFF451A1A),
      border: Color(0xFF7F1D1D),
    ),
    extended: BadgePalette(
      foreground: Color(0xFFFBBF24),
      background: Color(0xFF45260A),
      border: Color(0xFF78350F),
    ),
  );

  @override
  AppColorsExtension copyWith({
    Color? success,
    Color? successContainer,
    Color? warning,
    Color? warningContainer,
    Color? disabled,
    BadgePalette? notStarted,
    BadgePalette? inProgress,
    BadgePalette? completed,
    BadgePalette? overdue,
    BadgePalette? extended,
  }) {
    return AppColorsExtension(
      success: success ?? this.success,
      successContainer: successContainer ?? this.successContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      disabled: disabled ?? this.disabled,
      notStarted: notStarted ?? this.notStarted,
      inProgress: inProgress ?? this.inProgress,
      completed: completed ?? this.completed,
      overdue: overdue ?? this.overdue,
      extended: extended ?? this.extended,
    );
  }

  @override
  AppColorsExtension lerp(ThemeExtension<AppColorsExtension>? other, double t) {
    if (other is! AppColorsExtension) return this;
    return AppColorsExtension(
      success: Color.lerp(success, other.success, t)!,
      successContainer: Color.lerp(successContainer, other.successContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t)!,
      disabled: Color.lerp(disabled, other.disabled, t)!,
      notStarted: BadgePalette.lerp(notStarted, other.notStarted, t),
      inProgress: BadgePalette.lerp(inProgress, other.inProgress, t),
      completed: BadgePalette.lerp(completed, other.completed, t),
      overdue: BadgePalette.lerp(overdue, other.overdue, t),
      extended: BadgePalette.lerp(extended, other.extended, t),
    );
  }
}

/// Brand, Light/Dark ColorSchemes & preset course palette matching Figcraft.
abstract final class AppColors {
  static const Color brandSky = Color(0xFF0EA5E9);
  static const Color brandBlue = Color(0xFF2563EB);
  static const Color brandSlate = Color(0xFF0F172A);
  static const Color brandAmber = Color(0xFFF59E0B);

  static const List<String> courseColorHexPresets = [
    '#2563EB', // Cobalt Blue
    '#0D9488', // Teal
    '#7C3AED', // Violet
    '#D97706', // Amber
    '#E11D48', // Crimson Rose
    '#16A34A', // Emerald
    '#0284C7', // Sky Blue
    '#4F46E5', // Indigo
  ];

  static Color fromHex(String hex) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      return Color(int.parse('FF$cleaned', radix: 16));
    }
    if (cleaned.length == 8) {
      return Color(int.parse(cleaned, radix: 16));
    }
    return brandBlue;
  }

  static const ColorScheme lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF2563EB),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFEFF6FF),
    onPrimaryContainer: Color(0xFF1D4ED8),
    secondary: Color(0xFF0D9488),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFCCFBF1),
    onSecondaryContainer: Color(0xFF0F766E),
    tertiary: Color(0xFF7C3AED),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFF3E8FF),
    onTertiaryContainer: Color(0xFF6D28D9),
    error: Color(0xFFDC2626),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFEF2F2),
    onErrorContainer: Color(0xFFB91C1C),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF0F172A),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF8FAFC),
    surfaceContainer: Color(0xFFFFFFFF),
    surfaceContainerHigh: Color(0xFFF1F5F9),
    surfaceContainerHighest: Color(0xFFE2E8F0),
    onSurfaceVariant: Color(0xFF475569),
    outline: Color(0xFFCBD5E1),
    outlineVariant: Color(0xFFE2E8F0),
    shadow: Color(0x140F172A),
    scrim: Color(0x80000000),
    inverseSurface: Color(0xFF0F172A),
    onInverseSurface: Color(0xFFF8FAFC),
    inversePrimary: Color(0xFF8AB4F8),
  );

  static const ColorScheme darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF8AB4F8),
    onPrimary: Color(0xFF10223D),
    primaryContainer: Color(0xFF233B63),
    onPrimaryContainer: Color(0xFFD6E5FF),
    secondary: Color(0xFF5EEAD4),
    onSecondary: Color(0xFF042F2E),
    secondaryContainer: Color(0xFF115E59),
    onSecondaryContainer: Color(0xFFCCFBF1),
    tertiary: Color(0xFFC084FC),
    onTertiary: Color(0xFF2E1065),
    tertiaryContainer: Color(0xFF4C1D95),
    onTertiaryContainer: Color(0xFFF3E8FF),
    error: Color(0xFFF87171),
    onError: Color(0xFF450A0A),
    errorContainer: Color(0xFF451A1A),
    onErrorContainer: Color(0xFFFCA5A5),
    surface: Color(0xFF171E2A),
    onSurface: Color(0xFFF1F5F9),
    surfaceContainerLowest: Color(0xFF0C0F16),
    surfaceContainerLow: Color(0xFF1B2330),
    surfaceContainer: Color(0xFF202A39),
    surfaceContainerHigh: Color(0xFF293548),
    surfaceContainerHighest: Color(0xFF334158),
    onSurfaceVariant: Color(0xFFAAB6C5),
    outline: Color(0xFF465366),
    outlineVariant: Color(0xFF303B4C),
    shadow: Color(0x40000000),
    scrim: Color(0xB3000000),
    inverseSurface: Color(0xFFF1F5F9),
    onInverseSurface: Color(0xFF0F172A),
    inversePrimary: Color(0xFF2563EB),
  );
}

extension AppThemeColorsContext on BuildContext {
  ColorScheme get cs => Theme.of(this).colorScheme;
  AppColorsExtension get appColors =>
      Theme.of(this).extension<AppColorsExtension>() ?? AppColorsExtension.light;
  TextTheme get tt => Theme.of(this).textTheme;
}
