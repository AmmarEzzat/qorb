import 'package:flutter/material.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import '../utils/Colors.dart';

class PatientCard extends StatelessWidget {
  final String name;
  final String nameAr;
  final String username;
  final String timeAgo;
  final String? patientPhotoUrl;
  const PatientCard({
    super.key,
    required this.name,
    required this.nameAr,
    required this.username,
   this.patientPhotoUrl,

    this.timeAgo = "2 hours ago",
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: AppSpacing.cardMarginBottom,
      padding: AppSpacing.cardPaddingSM,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: AppSizes.avatarMD / 2,
            backgroundColor: Colors.white,
            backgroundImage: patientPhotoUrl != null
                ? NetworkImage(patientPhotoUrl!)
                : null,
            child: patientPhotoUrl == null
                ? Icon(Icons.person,
                color: AppColors.blueColor, size: AppSizes.iconMD)
                : null,
          ),
          AppSpacing.wMD,
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.xl),
                ),
                Text(
                  nameAr,
                  style: TextStyle(color: AppColors.greyColor, fontSize: AppSizes.md),
                ),
                Text(
                  username,
                  style: TextStyle(color: AppColors.greyColor, fontSize: AppSizes.md),
                ),
              ],
            ),
          ),
          // Time
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  Icon(Icons.access_time, size: AppSizes.xs, color: AppColors.greyColor),
                  AppSpacing.wXS,
                  Text(
                    timeAgo, // ← هنا بيجي الوقت الحقيقي
                    style: TextStyle(color: AppColors.greyColor, fontSize: AppSizes.sm),
                  ),
                ],
              ),
            ],
          ),
          AppSpacing.wSM,
          Icon(Icons.arrow_forward_ios, size: AppSizes.iconSM, color: Colors.grey),
        ],
      ),
    );
  }
}
