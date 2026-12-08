import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryBackground = Color(0xFFFAF7F0); // Cream
  static const Color secondarySageGreen = Color(0xFF7A8B7B); // Sage Green
  static const Color accentSoftOrange = Color(0xFFE07A5F); // Soft Orange

  static const Color adminPrimary = Color(0xFF2C3E50);
  static const Color adminSecondary = Color(0xFF34495E);
  static const Color adminBackground = Color(0xFFF5F6FA);


  static ThemeData lightTheme = ThemeData(
    primaryColor: secondarySageGreen,
    scaffoldBackgroundColor: primaryBackground,
    colorScheme: const ColorScheme.light(
      primary: secondarySageGreen,
      secondary: accentSoftOrange,
      surface: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: secondarySageGreen,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: accentSoftOrange,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 40),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: secondarySageGreen, width: 2),
      ),
      labelStyle: const TextStyle(color: Colors.grey),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: accentSoftOrange,
      unselectedItemColor: Colors.grey,
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),
    cardTheme: CardThemeData(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      color: Colors.white,
    ),
  );
}