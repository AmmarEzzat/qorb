import 'package:flutter/material.dart';

import '../utils/app_spacing.dart';
import '../utils/app_sizes.dart';
import '../utils/Colors.dart';

class NotificationCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String titleAr;
  final String subtitle;
  final String time;
  final bool isUnread;
  final bool showMarkTaken;

  const NotificationCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.titleAr,
    required this.subtitle,
    required this.time,
    required this.isUnread,
    required this.showMarkTaken,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: AppSpacing.cardMarginBottom,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMD),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon
              Container(
                padding: AppSpacing.cardPaddingSM,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                ),
                child: Icon(icon, color: iconColor, size: AppSizes.iconMD),
              ),
              AppSpacing.wMD,

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: AppSizes.md,
                        )),
                    Text(titleAr,
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: AppSizes.sm,
                        )),
                    AppSpacing.hXS,
                    Text(subtitle,
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: AppSizes.sm,
                        )),
                    AppSpacing.hXS,
                    Row(
                      children: [
                        Icon(Icons.access_time,
                            size: AppSizes.xs, color: Colors.grey),
                        AppSpacing.wXS,
                        Text(time,
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: AppSizes.xs,
                            )),
                      ],
                    ),
                  ],
                ),
              ),

              // Unread Dot
              if (isUnread)
                Container(
                  width: AppSizes.spaceSM,
                  height: AppSizes.spaceSM,
                  decoration: BoxDecoration(
                    color: AppColors.blueColor,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),

          // Mark as Taken Button
          if (showMarkTaken) ...[
            AppSpacing.hMD,
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.greenColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                  ),
                ),
                icon: Icon(Icons.check_circle_outline,
                    color: Colors.white, size: AppSizes.iconSM),
                label: Text("Mark as Taken",
                    style: TextStyle(color: Colors.white, fontSize: AppSizes.md)),
                onPressed: () {},
              ),
            ),
          ],
        ],
      ),
    );
  }
}