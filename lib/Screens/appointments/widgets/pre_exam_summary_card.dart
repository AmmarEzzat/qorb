import 'package:flutter/material.dart';
import 'package:shafy/features/appointments/model/pre_exam_summary_model.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/app_spacing.dart';

class PreExamSummaryCard extends StatelessWidget {
  final PreExamSummaryModel summary;
  final String? patientName;
  final bool compact;

  const PreExamSummaryCard({
    super.key,
    required this.summary,
    this.patientName,
    this.compact = false,
  });

  static Future<void> showSummaryDialog(
    BuildContext context, {
    required PreExamSummaryModel summary,
    String? patientName,
  }) {
    return showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLG),
        ),
        contentPadding: EdgeInsets.zero,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: AppSpacing.cardPadding,
              decoration:  BoxDecoration(
                color: AppColors.blueColor,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppSizes.radiusLG),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.assignment, color: Colors.white),
                  AppSpacing.wSM,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                         Text(
                          'ملخص ما قبل الكشف 📋',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: AppSizes.md,
                          ),
                        ),
                        if (patientName != null && patientName.isNotEmpty)
                          Text(
                            'المريض: $patientName',
                            style:  TextStyle(
                              color: Colors.white70,
                              fontSize: AppSizes.xs,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: AppSpacing.cardPadding,
                child: PreExamSummaryCard(
                  summary: summary,
                  patientName: patientName,
                  compact: false,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color get _severityColor {
    switch (summary.severity) {
      case 'خفيف':
      case 'mild':
        return Colors.green;
      case 'شديد':
      case 'severe':
        return Colors.red;
      case 'متوسط':
      case 'moderate':
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.cardPaddingSM,
      decoration: BoxDecoration(
        color: Colors.blue.shade50.withOpacity(0.5),
        borderRadius: BorderRadius.circular(AppSizes.radiusMD),
        border: Border.all(color: AppColors.blueColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header row with Severity badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(Icons.health_and_safety_outlined,
                        color: AppColors.blueColor, size: AppSizes.iconSM),
                    AppSpacing.wXS,
                    Flexible(
                      child: Text(
                        'ملخص الأعراض الطبي',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: AppSizes.sm,
                          color: AppColors.blueColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              AppSpacing.wXS,
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSizes.spaceSM,
                  vertical: AppSizes.spaceXS,
                ),
                decoration: BoxDecoration(
                  color: _severityColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                  border: Border.all(color: _severityColor, width: 1),
                ),
                child: Text(
                  'شدة الأعراض: ${summary.severity}',
                  style: TextStyle(
                    color: _severityColor,
                    fontWeight: FontWeight.bold,
                    fontSize: AppSizes.xs,
                  ),
                ),
              ),
            ],
          ),

           Divider(height: AppSizes.spaceMD),

          // Symptoms list
          if (summary.symptoms.isNotEmpty) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                 Icon(Icons.sick_outlined,
                    size: AppSizes.sm, color: Colors.grey),
                AppSpacing.wXS,
                Text(
                  'الأعراض والشكوى:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: AppSizes.xs,
                    color: Colors.grey.shade800,
                  ),
                ),
              ],
            ),
            AppSpacing.hXS,
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: summary.symptoms.map((symptom) {
                return Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSizes.spaceSM,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Text(
                    symptom,
                    style: TextStyle(
                      fontSize: AppSizes.xs,
                      fontWeight: FontWeight.w600,
                      color: Colors.blue.shade900,
                    ),
                  ),
                );
              }).toList(),
            ),
            AppSpacing.hSM,
          ],

          // Onset / Duration
          if (summary.duration.isNotEmpty) ...[
            Row(
              children: [
                 Icon(Icons.timer_outlined,
                    size: AppSizes.sm, color: Colors.grey),
                AppSpacing.wXS,
                Text(
                  'بدء الأعراض: ',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: AppSizes.xs,
                    color: Colors.grey.shade800,
                  ),
                ),
                Text(
                  summary.duration,
                  style: TextStyle(
                    fontSize: AppSizes.xs,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            AppSpacing.hSM,
          ],

          // Chronic diseases & medications
          if (summary.chronicDiseases?.isNotEmpty == true ||
              summary.medications?.isNotEmpty == true) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                 Icon(Icons.medication_outlined,
                    size: AppSizes.sm, color: Colors.purple),
                AppSpacing.wXS,
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: 'أدوية / أمراض مزمنة: ',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: AppSizes.xs,
                            color: Colors.purple.shade900,
                          ),
                        ),
                        TextSpan(
                          text: summary.chronicDiseases ?? summary.medications,
                          style: TextStyle(
                            fontSize: AppSizes.xs,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            AppSpacing.hSM,
          ],

          // Patient additional notes
          if (summary.additionalNotes?.isNotEmpty == true) ...[
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(AppSizes.spaceSM),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Icon(Icons.notes, size: AppSizes.sm, color: Colors.grey),
                  AppSpacing.wXS,
                  Expanded(
                    child: Text(
                      summary.additionalNotes!,
                      style: TextStyle(
                        fontSize: AppSizes.xs,
                        color: Colors.grey.shade800,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
