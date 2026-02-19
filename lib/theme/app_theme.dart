import 'package:flutter/material.dart';

class AppTheme {
  //  Change colors here
  static const Color primaryBlue = Color(0xFF008CBA);
  static const Color secondaryGreen = Color(0xFF8DC63F);
  static const Color thirdOrange = Color(0xFFFB7100);

  // IMPROVED BACKGROUND COLORS
  static const Color backgroundLight = Color(0xFFFFFFFF);
  static const Color backgroundColor = Color(0xFFF1F1F1);
  static const Color cardWhite = Colors.white;
  static const Color textMain = Color(0xFF2D3436); // Soft black for better readability
  
  //Home
  static const Color textGrey = Color(0xFF686868);
  static const Color cardBg = Color.fromARGB(255, 250, 250, 250);
  static const Color pinkRed = Color(0xFFDC297F);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      primaryColor: primaryBlue,
      scaffoldBackgroundColor: backgroundLight,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryBlue,
        primary: primaryBlue,
        secondary: secondaryGreen,
        surface: cardWhite,
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: primaryBlue, width: 2),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryBlue,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 55),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          elevation: 2,
        ),
      ),

      textTheme: const TextTheme(
        headlineLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.black87),
        bodyMedium: TextStyle(fontSize: 16, color: Colors.grey),
      ),
    );
  }
}