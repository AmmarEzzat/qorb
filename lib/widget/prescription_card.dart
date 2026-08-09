

import 'package:flutter/material.dart';
import '../../features/view_model/record_model.dart';
import '../../utils/Colors.dart';

class PrescriptionCard extends StatelessWidget {
  final RecordModel record;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const PrescriptionCard({
    super.key,
    required this.record,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isForFamily = record.isFamilyMember;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: 12),
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border(
            right: BorderSide(
              color: isForFamily
                  ? Colors.teal
                  : AppColors.greenColor,
              width: 4,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Owner Banner ← لو لفرد الأسرة
            if (isForFamily) ...[
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.purple.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.family_restroom,
                        size: 14, color: Colors.teal),
                    SizedBox(width: 6),
                    Text(
                      "هذه الروشتة لـ: ${record.patientName}",
                      style: TextStyle(
                        color: Colors.teal,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 10),
            ],
            Row(
              children: [
                // Icon
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: (isForFamily
                            ? Colors.teal
                            : AppColors.greenColor)
                        .withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.description_outlined,
                      color: isForFamily
                          ? Colors.teal
                          : AppColors.greenColor,
                      size: 24),
                ),
                SizedBox(width: 12),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.diagnosis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 4),
                      Text("د. ${record.doctorName}",
                          style: TextStyle(
                            color: isForFamily
                                ? Colors.teal
                                : AppColors.greenColor,
                            fontSize: 12,
                          )),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.medication_outlined,
                              size: 12, color: Colors.grey),
                          SizedBox(width: 4),
                          Text(
                              "${record.medicines.length} أدوية",
                              style: TextStyle(
                                  color: Colors.grey, fontSize: 11)),
                          SizedBox(width: 12),
                          Icon(Icons.calendar_today_outlined,
                              size: 12, color: Colors.grey),
                          SizedBox(width: 4),
                          Text(
                              record.date.toString().substring(0, 10),
                              style: TextStyle(
                                  color: Colors.grey, fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                ),

                // Arrow + Delete
                Column(
                  children: [
                    Icon(Icons.arrow_forward_ios,
                        size: 14, color: Colors.grey),
                    if (onDelete != null) ...[
                      SizedBox(height: 8),
                      GestureDetector(
                          onTap: onDelete,
                          child: Icon(Icons.delete_outline,
                              size: 18, color: Colors.red.shade300)),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}