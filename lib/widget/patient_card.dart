import 'package:flutter/material.dart';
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
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: Colors.white,
            backgroundImage: patientPhotoUrl != null
                ? NetworkImage(patientPhotoUrl!)
                : null,
            child: patientPhotoUrl == null
                ? Icon(Icons.person,
                color: AppColors.blueColor, size: 25)
                : null,
          ),
          SizedBox(width: 12),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                ),
                Text(
                  nameAr,
                  style: TextStyle(color: AppColors.greyColor, fontSize: 13),
                ),
                Text(
                  username,
                  style: TextStyle(color: AppColors.greyColor, fontSize: 13),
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
                  Icon(Icons.access_time, size: 12, color: AppColors.greyColor),
                  SizedBox(width: 4),
                  Text(
                    timeAgo, // ← هنا بيجي الوقت الحقيقي
                    style: TextStyle(color: AppColors.greyColor, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(width: 8),
          Icon(Icons.arrow_forward_ios, size: 18, color: Colors.grey),
        ],
      ),
    );
  }
}