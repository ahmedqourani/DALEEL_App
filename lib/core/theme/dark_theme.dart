import 'package:flutter/material.dart';

import 'app_theme.dart';

const Color _darkBackground = Color(0xFF0D1D25);
const Color _darkCard = Color(0xFF1B252A);
const Color _darkText = Color(0xFFF2F7F8);
const Color _darkTextSecondary = Color(0xFFB2C8CF);
const Color _darkStroke = Color(0xFF35444B);

ThemeData buildDarkTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  final textTheme = base.textTheme.apply(
    fontFamily: 'Poppins',
    fontFamilyFallback: const ['Zain'],
    bodyColor: _darkText,
    displayColor: _darkText,
  );

  return base.copyWith(
    canvasColor: _darkCard,
    menuTheme: const MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(_darkCard),
        surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
    timePickerTheme: const TimePickerThemeData(backgroundColor: _darkCard),
    dividerColor: const Color(0xFFD8E5E8),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: _darkCard,
      modalBackgroundColor: _darkCard,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    tabBarTheme: const TabBarThemeData(
      dividerHeight: 0,
      labelStyle: TextStyle(
        fontFamily: 'Zain',
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelStyle: TextStyle(fontFamily: 'Zain', fontSize: 17),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: _darkCard,
      surfaceTintColor: Colors.transparent,
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: _darkCard,
      surfaceTintColor: Colors.transparent,
    ),
    datePickerTheme: const DatePickerThemeData(
      backgroundColor: _darkCard,
      surfaceTintColor: Colors.transparent,
    ),
    dropdownMenuTheme: const DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(_darkCard),
        surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.bright,
      selectionColor: Color(0x668CD6DF),
      selectionHandleColor: AppColors.bright,
    ),
    scaffoldBackgroundColor: _darkBackground,
    primaryColor: AppColors.primary,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
      primary: const Color(0xFF8CD6DF),
      secondary: AppColors.accent,
      onSecondary: AppColors.text,
      surface: _darkCard,
      onSurface: _darkText,
      onSurfaceVariant: _darkTextSecondary,
      error: AppColors.danger,
    ),
    textTheme: textTheme,

    appBarTheme: const AppBarTheme(
      backgroundColor: _darkBackground,
      foregroundColor: _darkText,
      elevation: 0,
      centerTitle: true,
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        textStyle: textTheme.titleMedium?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: _darkText,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: _darkStroke),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: _darkCard,
      hoverColor: Colors.transparent,
      focusColor: Colors.transparent,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _darkStroke),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _darkStroke),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
      ),
      hintStyle: textTheme.bodyMedium?.copyWith(color: _darkTextSecondary),
    ),

    cardTheme: CardThemeData(
      color: _darkCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: _darkStroke),
      ),
    ),

    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.primaryLight,
      selectedColor: AppColors.accent,
      labelStyle: textTheme.bodySmall?.copyWith(color: AppColors.text),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      side: BorderSide.none,
    ),

    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.primary,
      contentTextStyle: TextStyle(color: Colors.white),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
