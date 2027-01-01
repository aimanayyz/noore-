import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  AppColors._();
  static const burgundy = Color(0xFF6D263D);
  static const burgundyDeep = Color(0xFF45152A);
  static const dustyRose = Color(0xFFB76E79);
  static const blush = Color(0xFFF4DDE2);
  static const ivory = Color(0xFFFAF7F4);
  static const gold = Color(0xFFC5A46D);
  static const goldLight = Color(0xFFF1E2BC);
  static const charcoal = Color(0xFF3D3538);
}

class AppText {
  AppText._();

  static TextStyle display(
      double size, {
        Color color = AppColors.burgundy,
        FontWeight weight = FontWeight.w600,
        FontStyle style = FontStyle.normal,
        double height = 1.08,
      }) =>
      GoogleFonts.cormorantGaramond(
        fontSize: size,
        color: color,
        fontWeight: weight,
        fontStyle: style,
        height: height,
        letterSpacing: -0.4,
      );

  static TextStyle body(
      double size, {
        Color color = AppColors.charcoal,
        FontWeight weight = FontWeight.w400,
        double height = 1.45,
        double letterSpacing = 0,
      }) =>
      GoogleFonts.manrope(
        fontSize: size,
        color: color,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
      );
}

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.burgundy,
        primary: AppColors.burgundy,
        secondary: AppColors.gold,
        surface: AppColors.ivory,
      ),
      scaffoldBackgroundColor: AppColors.ivory,
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.burgundy,
        selectionHandleColor: AppColors.gold,
        selectionColor: Color(0x55C5A46D),
      ),
    );
  }
}