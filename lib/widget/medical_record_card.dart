import 'package:flutter/material.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/medical_record_details/medical_record_details_screen.dart';
import 'package:shafy/features/view_model/record_model.dart';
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
        margin: EdgeInsets.only(bottom: 12),
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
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
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.purple.shade50,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(8),
                    topRight: Radius.circular(8),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.family_restroom,
                        size: 14, color: Colors.purple),
                    SizedBox(width: 6),
                    Text(
                        "هذه الوصفة لـ: $ownerName",
                        style: TextStyle(
                          color: Colors.purple,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        )),
                  ],
                ),
              ),
              SizedBox(height: 8),
            ],

            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isForFamily
                        ? Colors.purple.shade50
                        : Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.description_outlined,
                      color: isForFamily
                          ? Colors.purple
                          : AppColors.blueColor,
                      size: 20),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          )),
                      SizedBox(height: 4),
                      Text(doctor,
                          style: TextStyle(
                              color: Colors.grey, fontSize: 12)),
                      Row(
                        children: [
                          Icon(Icons.calendar_today,
                              size: 11, color: Colors.grey),
                          SizedBox(width: 4),
                          Text(date,
                              style: TextStyle(
                                  color: Colors.grey, fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                ),

                if (showDelete && onDelete != null)
                  GestureDetector(
                    onTap: onDelete,
                    child: Icon(Icons.delete_outline,
                        color: Colors.red, size: 20),
                  )
                else
                  Icon(Icons.arrow_forward_ios,
                      size: 14, color: Colors.grey),
              ],
            ),
          ],
        ),
      ),
    );
  }
}