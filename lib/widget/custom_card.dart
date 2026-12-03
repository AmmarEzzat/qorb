import 'package:flutter/material.dart';

import '../utils/app_spacing.dart';
import '../utils/app_sizes.dart';
import '../utils/Colors.dart';
import '../utils/app_Styles.dart';

class RoleCard extends StatelessWidget {
  final String title;
  final String titleAr;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final bool isSelected;
  final VoidCallback onTap;

  const RoleCard({
    super.key,
    required this.title,
    required this.titleAr,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: AppSpacing.cardPadding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppSizes.radiusLG),
          border: Border.all(
            color: isSelected ? AppColors.blueColor : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.shade200,
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon Box
            Container(
              padding: AppSpacing.cardPaddingSM,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppSizes.radiusMD),
              ),
              child: Icon(icon, color: iconColor, size: AppSizes.iconLG),
            ),
            AppSpacing.wLG,
            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppStyles.semi16black),
                  Text(titleAr, style: AppStyles.w800grey),
                  Text(subtitle, style: AppStyles.w800grey.copyWith(fontSize: AppSizes.sm)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: AppSizes.iconSM, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
