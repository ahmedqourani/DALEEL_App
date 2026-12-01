import 'package:flutter/material.dart';

import 'dark_theme.dart';
import 'light_theme.dart';

class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF075E6B);

  static const Color primaryBanner = Color(0xFF075E6B);

  static const Color addAction = Color(0xFF809028);
  static const Color bright = Color(0xFF8CD6DF);

  static const Color accent = Color(0xFFC5E86C);

  static const Color primaryLight = Color(0xFFDDECEF);

  static const Color background = Color(0xFFF3F7F8);

  static const Color card = Colors.white;

  static const Color text = Color(0xFF142B34);

  static const Color textSecondary = Color(0xFF5B737A);

  static const Color stroke = Color(0xFFD8E5E8);

  static const Color danger = Color(0xFFC83838);

  static const Color success = Color(0xFF4C8C2B);

  static const Color warning = Color(0xFFB8860B);
}

class AppTheme {
  AppTheme._();

  static ThemeData get light => buildLightTheme();

  static ThemeData get dark => buildDarkTheme();
}
