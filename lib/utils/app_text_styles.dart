// lib/utils/app_text_styles.dart

import 'package:flutter/material.dart';
import 'app_sizes.dart';
import 'Colors.dart';

class AppTextStyles {
  // ━━━ Display ━━━
  static TextStyle get displayLG => TextStyle(
    fontSize: AppSizes.xl5,
    fontWeight: FontWeight.w800,
    color: Colors.black87,
    height: 1.2,
  );

  static TextStyle get displayMD => TextStyle(
    fontSize: AppSizes.xl4,
    fontWeight: FontWeight.bold,
    color: Colors.black87,
    height: 1.3,
  );

  // ━━━ Heading ━━━
  static TextStyle get h1 => TextStyle(
    fontSize: AppSizes.xl3,
    fontWeight: FontWeight.bold,
    color: Colors.black87,
    height: 1.3,
  );

  static TextStyle get h2 => TextStyle(
    fontSize: AppSizes.xl2,
    fontWeight: FontWeight.bold,
    color: Colors.black87,
    height: 1.4,
  );

  static TextStyle get h3 => TextStyle(
    fontSize: AppSizes.xl,
    fontWeight: FontWeight.w600,
    color: Colors.black87,
    height: 1.4,
  );

  static TextStyle get h4 => TextStyle(
    fontSize: AppSizes.lg,
    fontWeight: FontWeight.w600,
    color: Colors.black87,
    height: 1.5,
  );

  // ━━━ Body ━━━
  static TextStyle get bodyLG => TextStyle(
    fontSize: AppSizes.lg,
    fontWeight: FontWeight.normal,
    color: Colors.black87,
    height: 1.6,
  );

  static TextStyle get bodyMD => TextStyle(
    fontSize: AppSizes.md,
    fontWeight: FontWeight.normal,
    color: Colors.black87,
    height: 1.6,
  );

  static TextStyle get bodySM => TextStyle(
    fontSize: AppSizes.sm,
    fontWeight: FontWeight.normal,
    color: Colors.black54,
    height: 1.5,
  );

  // ━━━ Label ━━━
  static TextStyle get labelLG => TextStyle(
    fontSize: AppSizes.md,
    fontWeight: FontWeight.w600,
    color: Colors.black87,
    letterSpacing: 0.1,
  );

  static TextStyle get labelMD => TextStyle(
    fontSize: AppSizes.sm,
    fontWeight: FontWeight.w600,
    color: Colors.black87,
    letterSpacing: 0.1,
  );

  static TextStyle get labelSM => TextStyle(
    fontSize: AppSizes.xs,
    fontWeight: FontWeight.w500,
    color: Colors.black54,
    letterSpacing: 0.2,
  );

  // ━━━ White Variants ━━━
  static TextStyle get h1White => h1.copyWith(color: Colors.white);
  static TextStyle get h2White => h2.copyWith(color: Colors.white);
  static TextStyle get h3White => h3.copyWith(color: Colors.white);
  static TextStyle get bodyMDWhite => bodyMD.copyWith(
      color: Colors.white70);
  static TextStyle get labelMDWhite => labelMD.copyWith(
      color: Colors.white);

  // ━━━ Colored Variants ━━━
  static TextStyle get bodyBlue => bodyMD.copyWith(
      color: AppColors.blueColor);
  static TextStyle get bodyGreen => bodyMD.copyWith(
      color: AppColors.greenColor);
  static TextStyle get bodyGrey => bodyMD.copyWith(
      color: Colors.grey);
  static TextStyle get bodyRed => bodyMD.copyWith(
      color: Colors.red);
}