import 'package:flutter/material.dart';

class AppSizes {
  // ← قيم افتراضية عشان ميكراشش لو اتقرأ قبل الـ init
  static double _width = 375;
  static double _height = 812;


  static void init(BuildContext context) {
    _width = MediaQuery.of(context).size.width;
    _height = MediaQuery.of(context).size.height;
    // ← نتجاهل تفضيلات النظام للـ font size
    // عشان الخطوط متبوظش لو المستخدم عدّل إعدادات الموبايل

  }

  // ━━━ Screen Dimensions ━━━
  static double get width => _width;
  static double get height => _height;

  // ━━━ Responsive Width ━━━
  static double w(double percent) => _width * percent / 100;

  // ━━━ Responsive Height ━━━
  static double h(double percent) => _height * percent / 100;

  // ━━━ Typography Scale ━━━
  // Base: 375px (iPhone SE width)
  static double _sp(double size) =>
      (size * _width / 375).clamp(size * 0.8, size * 1.3);

  // Font Sizes
  static double get xs   => _sp(10);
  static double get sm   => _sp(12);
  static double get md   => _sp(14);
  static double get lg   => _sp(16);
  static double get xl   => _sp(18);
  static double get xl2  => _sp(20);
  static double get xl3  => _sp(24);
  static double get xl4  => _sp(28);
  static double get xl5  => _sp(32);

  // Spacing
  static double get spaceXS  => _sp(4);
  static double get spaceSM  => _sp(8);
  static double get spaceMD  => _sp(12);
  static double get spaceLG  => _sp(16);
  static double get spaceXL  => _sp(20);
  static double get spaceXX  => _sp(24);
  static double get spaceXXL => _sp(32);

  // Border Radius
  static double get radiusSM  => _sp(8);
  static double get radiusMD  => _sp(12);
  static double get radiusLG  => _sp(16);
  static double get radiusXL  => _sp(20);
  static double get radiusXXL => _sp(30);

  // Icon Sizes
  static double get iconSM => _sp(18);
  static double get iconMD => _sp(22);
  static double get iconLG => _sp(28);
  static double get iconXL => _sp(36);

  // Avatar Sizes
  static double get avatarSM => _sp(30);
  static double get avatarMD => _sp(40);
  static double get avatarLG => _sp(50);

  // Button Height
  static double get btnSM => _sp(40);
  static double get btnMD => _sp(50);
  static double get btnLG => _sp(56);

  // ━━━ Breakpoints ━━━
  static bool get isSmallPhone => _width < 360;
  static bool get isNormalPhone => _width >= 360 && _width < 414;
  static bool get isLargePhone => _width >= 414 && _width < 600;
  static bool get isTablet => _width >= 600;
}