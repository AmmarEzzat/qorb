import 'package:flutter/material.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/medical_record_details/medical_record_details_screen.dart';
import 'package:shafy/features/view_model/record_model.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import '../utils/Colors.dart';

class MedicalRecordCard extends StatelessWidget {
  final String title;
  final String type;
  final String doctor;
  final String date;
  final RecordModel? record;
  final bool showDelete;
  final VoidCallback? onDelete;

  const MedicalRecordCard({
    super.key,
    required this.title,
    required this.type,
    required this.doctor,
    required this.date,
    this.record,
    this.showDelete = false,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isForFamily = record?.isFamilyMember == true;
    final ownerName = record?.patientName ?? '';

    return GestureDetector(
      onTap: () {
        if (record != null) {
          Navigator.pushNamed(
            context,
            MedicalRecordDetailsScreen.route,
            arguments: record,
          );
        }
      },
      child: Container(
        margin: AppSpacing.cardMarginBottom,
        padding: AppSpacing.cardPaddingSM,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppSizes.radiusMD),
          border: isForFamily
              ? Border.all(color: Colors.purple.shade200)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ← Owner Banner لو لفرد الأسرة
            if (isForFamily) ...[
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                    horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceXS),
                decoration: BoxDecoration(
                  color: Colors.purple.shade50,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(AppSizes.radiusSM),
                    topRight: Radius.circular(AppSizes.radiusSM),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.family_restroom,
                        size: AppSizes.sm, color: Colors.purple),
                    AppSpacing.wXS,
                    Text(
                        "هذه الوصفة لـ: $ownerName",
                        style: TextStyle(
                          color: Colors.purple,
                          fontSize: AppSizes.sm,
                          fontWeight: FontWeight.bold,
                        )),
                  ],
                ),
              ),
              AppSpacing.hSM,
            ],

            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(AppSizes.spaceSM),
                  decoration: BoxDecoration(
                    color: isForFamily
                        ? Colors.purple.shade50
                        : Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                  ),
                  child: Icon(Icons.description_outlined,
                      color: isForFamily
                          ? Colors.purple
                          : AppColors.blueColor,
                      size: AppSizes.iconMD),
                ),
                AppSpacing.wMD,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: AppSizes.md,
                          )),
                      AppSpacing.hXS,
                      Text(doctor,
                          style: TextStyle(
                              color: Colors.grey, fontSize: AppSizes.sm)),
                      Row(
                        children: [
                          Icon(Icons.calendar_today,
                              size: AppSizes.xs, color: Colors.grey),
                          AppSpacing.wXS,
                          Text(date,
                              style: TextStyle(
                                  color: Colors.grey, fontSize: AppSizes.xs)),
                        ],
                      ),
                    ],
                  ),
                ),

                if (showDelete && onDelete != null)
                  GestureDetector(
                    onTap: onDelete,
                    child: Icon(Icons.delete_outline,
                        color: Colors.red, size: AppSizes.iconMD),
                  )
                else
                  Icon(Icons.arrow_forward_ios,
                      size: AppSizes.sm, color: Colors.grey),
              ],
            ),
          ],
        ),
      ),
    );
  }
}