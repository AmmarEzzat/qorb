// lib/utils/app_theme.dart

import 'package:flutter/material.dart';
import 'Colors.dart';
import 'app_sizes.dart';

class AppTheme {
  static ThemeData get theme => ThemeData(
    fontFamily: 'Cairo',
    scaffoldBackgroundColor: Colors.grey.shade100,

    appBarTheme: AppBarTheme(
      elevation: 0,
      centerTitle: true,
      backgroundColor: AppColors.blueColor,
      iconTheme: IconThemeData(color: Colors.white),
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 16, // ← قيمة ثابتة هنا بس
        fontWeight: FontWeight.bold,
      ),
    ),

    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12)), // ← ثابتة
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        minimumSize: Size(double.infinity, 50), // ← ثابتة
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)), // ← ثابتة
        textStyle: TextStyle(
          fontSize: 16, // ← ثابتة
          fontWeight: FontWeight.bold,
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: Size(double.infinity, 50), // ← ثابتة
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)), // ← ثابتة
        textStyle: TextStyle(
          fontSize: 16, // ← ثابتة
          fontWeight: FontWeight.bold,
        ),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: EdgeInsets.symmetric(
        horizontal: 16, // ← ثابتة
        vertical: 12,   // ← ثابتة
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12), // ← ثابتة
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12), // ← ثابتة
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12), // ← ثابتة
        borderSide: BorderSide(
            color: AppColors.blueColor, width: 2),
      ),
      labelStyle: TextStyle(color: Colors.grey),
      hintStyle: TextStyle(color: Colors.grey.shade400),
    ),
  );
}