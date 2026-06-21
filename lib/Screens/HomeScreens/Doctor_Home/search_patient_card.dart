import 'package:flutter/material.dart';
import 'package:shafy/utils/Colors.dart';

class SearchPatientCard extends StatelessWidget {
  final String name;
  final String username;
  final String age;
  final VoidCallback onSelect;

  const SearchPatientCard({
    super.key,
    required this.name,
    required this.username,
    required this.age,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    var height=MediaQuery.of(context).size.height;
    var width=MediaQuery.of(context).size.width;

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
            backgroundColor: AppColors.blueColor.withOpacity(0.1),
            child: Icon(Icons.person, color: AppColors.blueColor),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15)),
                Row(
                  children: [
                    Text("@$username",
                        style: TextStyle(
                            color: AppColors.blueColor, fontSize: 12)),
                    SizedBox(width: width*0.05),
                    Text("Age: $age",
                        style: TextStyle(
                            color: Colors.grey, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),

          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.blueColor,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: onSelect,
            child: Text("اختيار",
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}