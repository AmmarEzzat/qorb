import 'package:flutter/material.dart';


import '../utils/app_spacing.dart';
import '../utils/app_sizes.dart';
import '../utils/Colors.dart';
import '../utils/app_Styles.dart';

// lib/widget/stat_card.dart

class StatCard extends StatelessWidget {
  final String number;
  final String label;
  final IconData? icon;
  final Color? color;

  const StatCard({
    super.key,
    required this.number,
    required this.label,
    this.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.greenColor;
    return Container(
      width: AppSizes.w(28),
      padding: EdgeInsets.symmetric(vertical: AppSizes.spaceMD, horizontal: AppSizes.spaceSM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
        boxShadow: [
          BoxShadow(
              color: c.withOpacity(0.1),
              blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          if (icon != null)
            Icon(icon, color: c, size: AppSizes.iconMD),
          AppSpacing.hXS,
          Text(number,
              style: TextStyle(
                fontSize: AppSizes.xl2,
                fontWeight: FontWeight.bold,
                color: c,
              )),
          Text(label,
              style: TextStyle(
                  color: Colors.grey, fontSize: AppSizes.xs)),
        ],
      ),
    );
  }
}
