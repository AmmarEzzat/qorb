import 'dart:core';

import 'package:flutter/material.dart';

import '../utils/Colors.dart';


class PatientCard extends StatelessWidget {
  String name;
  String nameAr;
  String username;
  // String status;
  // bool isActive;

  PatientCard({
    super.key,
    required this.name,
    // this.isActive = true,
    required this.nameAr,
    // required this.status,
    required this.username,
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
            backgroundColor: Colors.grey.shade200,
            child: Icon(Icons.person, color: Colors.grey),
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
                  style: TextStyle(color: AppColors.greyColor, fontSize: 15),
                ),
                Text(
                  username,
                  style: TextStyle(color: AppColors.greyColor, fontSize: 15),
                ),
              ],
            ),
          ),
          // Status + Time
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Container(
              //   padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              //   decoration: BoxDecoration(
              //     color: isActive
              //         ? Colors.green.shade50
              //         : Colors.orange.shade50,
              //     borderRadius: BorderRadius.circular(8),
              //   ),
              //   // child: Text(
              //   //   status,
              //   //   style: TextStyle(
              //   //     color: isActive ? Colors.green : Colors.orange,
              //   //     fontSize: 13,
              //   //   ),
              //   // ),
              // ),
              SizedBox(height: 4),
              Text(
                "2 hours ago",
                style: TextStyle(color: AppColors.greyColor, fontSize: 15),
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
