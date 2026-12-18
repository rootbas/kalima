import 'package:flutter/material.dart';

abstract final class DraculaColors {
  static const background = Color(0xFF282A36);
  static const surface = Color(0xFF343746);
  static const currentLine = Color(0xFF44475A);
  static const foreground = Color(0xFFAEB2BE);
  static const comment = Color(0xFF6272A4);
  static const cyan = Color(0xFF8BE9FD);
  static const green = Color(0xFF50FA7B);
  static const orange = Color(0xFFFFB86C);
  static const pink = Color(0xFFFF79C6);
  static const blue = Color(0xFF6D9EEB);
  static const red = Color(0xFFFF5555);
  static const yellow = Color(0xFFF1FA8C);
}

ThemeData createDraculaTheme() {
  const colorScheme = ColorScheme.dark(
    primary: DraculaColors.blue,
    onPrimary: DraculaColors.background,
    primaryContainer: Color(0xFF2F405F),
    onPrimaryContainer: DraculaColors.foreground,
    secondary: DraculaColors.pink,
    onSecondary: DraculaColors.background,
    secondaryContainer: Color(0xFF52354F),
    onSecondaryContainer: DraculaColors.foreground,
    tertiary: DraculaColors.cyan,
    onTertiary: DraculaColors.background,
    error: DraculaColors.red,
    onError: DraculaColors.background,
    surface: DraculaColors.surface,
    onSurface: DraculaColors.foreground,
    surfaceContainerHighest: DraculaColors.currentLine,
    outline: DraculaColors.comment,
    outlineVariant: Color(0xFF53566A),
  );

  return ThemeData(
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: DraculaColors.background,
    useMaterial3: true,
    appBarTheme: const AppBarTheme(
      backgroundColor: DraculaColors.background,
      foregroundColor: DraculaColors.foreground,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: DraculaColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: DraculaColors.currentLine),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        foregroundColor: DraculaColors.background,
        backgroundColor: DraculaColors.blue,
        disabledBackgroundColor: DraculaColors.currentLine,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: DraculaColors.cyan,
        side: const BorderSide(color: DraculaColors.comment),
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: DraculaColors.currentLine,
      contentTextStyle: TextStyle(color: DraculaColors.foreground),
      actionTextColor: DraculaColors.pink,
    ),
  );
}
