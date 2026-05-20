import 'package:flutter/material.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/medical_record_details/medical_record_details_screen.dart';

import '../../../utils/Colors.dart';

class MedicalRecordCard extends StatelessWidget {
  final String title;
  final String type;
  final String doctor;
  final String date;

  const MedicalRecordCard({
    super.key,
    required this.title,
    required this.type,
    required this.doctor,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {
    bool isPrescription = type == "Prescription";

    return GestureDetector(

      onTap:() {
        Navigator.pushNamed(context, MedicalRecordDetailsScreen.route);

      },

      child: Container(
        margin: EdgeInsets.only(bottom: 12),
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            // Icon
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.description_outlined,
                  color: AppColors.blueColor, size: 20),
            ),
            SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(title,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          )),
                      SizedBox(width: 8),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isPrescription
                              ? Colors.blue.shade50
                              : Colors.green.shade50,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(type,
                            style: TextStyle(
                              color: isPrescription
                                  ? AppColors.blueColor
                                  : AppColors.greenColor,
                              fontSize: 10,
                            )),
                      ),
                    ],
                  ),
                  Text(doctor,
                      style: TextStyle(color: Colors.grey, fontSize: 12)),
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
            Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}