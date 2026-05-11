
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';



import 'Colors.dart';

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
}