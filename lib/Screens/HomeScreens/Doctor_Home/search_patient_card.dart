import 'package:flutter/material.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';

class SearchPatientCard extends StatelessWidget {
  final String name;
  final String username;
  final String age;
  final String? photoUrl;
  final VoidCallback onSelect;

  const SearchPatientCard({
    super.key,
    required this.name,
    required this.username,
    required this.age,
    required this.onSelect,
    this.photoUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: AppSpacing.cardMarginBottom,
      padding: AppSpacing.cardPaddingSM,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMD),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: AppSizes.avatarMD,
            height: AppSizes.avatarMD,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            clipBehavior: Clip.antiAlias,
            child: photoUrl != null && photoUrl!.trim().isNotEmpty
                ? Image.network(
              photoUrl!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Icon(
                  Icons.person,
                  color: Colors.grey,
                  size: AppSizes.iconMD,
                );
              },
            )
                : Icon(
              Icons.person,
              color: Colors.grey,
              size: AppSizes.iconMD,
            ),
          ),
          AppSpacing.wMD,

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: AppSizes.md,
                    color: Colors.black,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  "@$username • Age: $age",
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: AppSizes.sm,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          AppSpacing.wSM,

          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.blueColor,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: EdgeInsets.symmetric(
                horizontal: AppSizes.w(4),
                vertical: AppSizes.h(1),
              ),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusSM),
              ),
            ),
            onPressed: onSelect,
            child: Text(
              "اختيار",
              style: TextStyle(
                fontSize: AppSizes.sm,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
