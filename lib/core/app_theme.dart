import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const blue = Color(0xFF1559CB);
  static const green = Color(0xFF007960);
  static const ink = Color(0xFF102947);
  static const muted = Color(0xFF566B80);
  static const field = Color(0xFFEEF3F8);
  static const mint = Color(0xFFE1F6ED);
  static const border = Color(0xFFE0E9F0);
  static const sky = Color(0xFFCCEDFF);
  static const mist = Color(0xFFF6F9FC);
  static const ice = Color(0xFFE7F0FF);
  static const shadow = BoxShadow(
    color: Color(0x10132F52),
    blurRadius: 14,
    offset: Offset(0, 5),
  );

  static const heading = TextStyle(
    fontSize: 17,
    letterSpacing: -0.35,
    fontWeight: FontWeight.w600,
    color: ink,
    height: 1.35,
  );
  static const supporting = TextStyle(fontSize: 14, color: muted, height: 1.5);

  static final light = ThemeData(
    fontFamily: 'Poppins',
    scaffoldBackgroundColor: Colors.white,
    colorScheme: ColorScheme.fromSeed(
      seedColor: blue,
      primary: blue,
      secondary: green,
      surface: Colors.white,
      onSurface: ink,
    ),
    splashFactory: InkRipple.splashFactory,
    dividerColor: border,
    appBarTheme: const AppBarTheme(
      centerTitle: true,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      backgroundColor: Colors.white,
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: Colors.white,
      labelStyle: TextStyle(fontWeight: FontWeight.w500),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: blue,
        side: const BorderSide(color: Color(0xFFBDD1F2)),
        minimumSize: const Size(0, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: blue),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: blue,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: field,
      hintStyle: const TextStyle(fontSize: 14, color: muted),
      prefixIconColor: blue,
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: blue, width: 1.5),
      ),
    ),
  );
}
