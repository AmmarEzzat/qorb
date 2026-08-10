
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';



import 'Colors.dart';
import 'app_text_styles.dart';

class AppStyles {

  static TextStyle semi16black = GoogleFonts.inter(
    fontWeight: FontWeight.bold,
    fontSize: 16,
    color: AppColors.blackColor,
  );
  static TextStyle semi20white = GoogleFonts.inter(
    fontWeight: FontWeight.bold,
    fontSize:20,
    color: AppColors.whiteColor,
  );
  static TextStyle w800white = GoogleFonts.inter(
    fontWeight: FontWeight.w800,
    fontSize:20,
    color: AppColors.whiteColor,
  );
  static TextStyle w800grey = GoogleFonts.inter(
    fontWeight: FontWeight.w800,
    fontSize:20,
    color: AppColors.greyColor,
  );
  static TextStyle get h1  => AppTextStyles.h1;
  static TextStyle get h2    => AppTextStyles.h2;
  static TextStyle get h3    => AppTextStyles.h3;
  static TextStyle get h4  => AppTextStyles.h4;
  static TextStyle get bodyLG   => AppTextStyles.bodyLG;
  static TextStyle get bodyMD    => AppTextStyles.bodyMD;
  static TextStyle get bodySM      => AppTextStyles.bodySM;
  static TextStyle get bodyGrey   => AppTextStyles.bodyGrey;
  static TextStyle get bodyBlue    => AppTextStyles.bodyBlue;
  static TextStyle get bodyGreen   => AppTextStyles.bodyGreen;
  static TextStyle get labelLG     => AppTextStyles.labelLG;
  static TextStyle get labelMD     => AppTextStyles.labelMD;
  static TextStyle get h1White     => AppTextStyles.h1White;
  static TextStyle get h2White     => AppTextStyles.h2White;
  static TextStyle get h3White     => AppTextStyles.h3White;
  static TextStyle get bodyMDWhite => AppTextStyles.bodyMDWhite;
  static TextStyle get labelMDWhite => AppTextStyles.labelMDWhite;
}