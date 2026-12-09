import 'package:flutter/material.dart';
import 'package:notice_board/core/theme/app_spacing.dart';

/// Light and dark themes built from the suggested palette:
/// #0891B2 (primary), #E6F6FA (tint), #0F2530 (ink), #E5484D (error).
///
/// `secondary` is a darker teal used for small text and filled chips, because
/// #0891B2 is too light for small text on white.
abstract final class AppTheme {
  static ThemeData get light => _build(_lightScheme);
  static ThemeData get dark => _build(_darkScheme);

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF0891B2),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE6F6FA),
    onPrimaryContainer: Color(0xFF0F2530),
    secondary: Color(0xFF0E7490),
    onSecondary: Color(0xFFFFFFFF),
    error: Color(0xFFE5484D),
    onError: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF0F2530),
    onSurfaceVariant: Color(0xFF4F616B),
    surfaceContainerHighest: Color(0xFFE3E9ED),
    outline: Color(0xFF8A9AA3),
    outlineVariant: Color(0xFFD5DEE3),
    inverseSurface: Color(0xFF0F2530),
    onInverseSurface: Color(0xFFFFFFFF),
    inversePrimary: Color(0xFF7DD3E8),
  );

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF38BDD9),
    onPrimary: Color(0xFF052028),
    primaryContainer: Color(0xFF123340),
    onPrimaryContainer: Color(0xFFE6F1F5),
    secondary: Color(0xFF67E8F9),
    onSecondary: Color(0xFF04222B),
    error: Color(0xFFFF6B70),
    onError: Color(0xFF2A0A0B),
    surface: Color(0xFF0B1A22),
    onSurface: Color(0xFFE6F1F5),
    onSurfaceVariant: Color(0xFFA9BBC4),
    surfaceContainerHighest: Color(0xFF22343E),
    outline: Color(0xFF6F858F),
    outlineVariant: Color(0xFF2A3F4A),
    inverseSurface: Color(0xFFE6F1F5),
    onInverseSurface: Color(0xFF0F2530),
    inversePrimary: Color(0xFF0E7490),
  );

  static ThemeData _build(ColorScheme cs) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      brightness: cs.brightness,
    );
    return base.copyWith(
      scaffoldBackgroundColor: cs.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: cs.surface,
        foregroundColor: cs.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cs.surface,
        selectedColor: cs.secondary,
        checkmarkColor: cs.onSecondary,
        side: BorderSide(color: cs.outline),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          color: cs.onSurface,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: TextStyle(
          color: cs.onSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: cs.secondary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: cs.secondary,
          foregroundColor: cs.onSecondary,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: cs.inverseSurface,
        contentTextStyle: TextStyle(color: cs.onInverseSurface),
        actionTextColor: cs.inversePrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusM),
        ),
      ),
    );
  }
}
