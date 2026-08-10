// lib/utils/app_spacing.dart

import 'package:flutter/material.dart';
import 'app_sizes.dart';

class AppSpacing {
  // ━━━ Horizontal Padding ━━━
  static EdgeInsets get screenPadding => EdgeInsets.symmetric(
      horizontal: AppSizes.w(5)); // 5% من عرض الشاشة

  static EdgeInsets get cardPadding => EdgeInsets.all(
      AppSizes.spaceLG);

  static EdgeInsets get cardPaddingSM => EdgeInsets.all(
      AppSizes.spaceMD);

  // ━━━ Margin ━━━
  static EdgeInsets get cardMarginBottom => EdgeInsets.only(
      bottom: AppSizes.spaceMD);

  static EdgeInsets get sectionMargin => EdgeInsets.symmetric(
      vertical: AppSizes.spaceLG);

  // ━━━ SizedBox shortcuts ━━━
  static SizedBox get hXS => SizedBox(height: AppSizes.spaceXS);
  static SizedBox get hSM => SizedBox(height: AppSizes.spaceSM);
  static SizedBox get hMD => SizedBox(height: AppSizes.spaceMD);
  static SizedBox get hLG => SizedBox(height: AppSizes.spaceLG);
  static SizedBox get hXL => SizedBox(height: AppSizes.spaceXL);
  static SizedBox get hXX => SizedBox(height: AppSizes.spaceXX);
  static SizedBox get hXXL => SizedBox(height: AppSizes.spaceXXL);

  static SizedBox get wXS => SizedBox(width: AppSizes.spaceXS);
  static SizedBox get wSM => SizedBox(width: AppSizes.spaceSM);
  static SizedBox get wMD => SizedBox(width: AppSizes.spaceMD);
  static SizedBox get wLG => SizedBox(width: AppSizes.spaceLG);
  static SizedBox get wXL => SizedBox(width: AppSizes.spaceXL);
}
