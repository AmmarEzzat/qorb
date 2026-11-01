import 'package:flutter/material.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/app_spacing.dart';

class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? buttonText;
  final VoidCallback? onRetry;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.buttonText,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.greenColor.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 64,
                color: AppColors.greenColor,
              ),
            ),
            AppSpacing.hMD,
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppSizes.lg,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade800,
              ),
            ),
            AppSpacing.hSM,
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppSizes.sm,
                color: Colors.grey.shade600,
                height: 1.4,
              ),
            ),
            if (onRetry != null) ...[
              AppSpacing.hLG,
              ElevatedButton.icon(
                onPressed: onRetry,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.greenColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSizes.spaceLG,
                    vertical: AppSizes.spaceMD,
                  ),
                ),
                icon: const Icon(Icons.refresh, color: Colors.white, size: 18),
                label: Text(
                  buttonText ?? "إعادة المحاولة",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
