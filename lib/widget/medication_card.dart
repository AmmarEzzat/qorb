import 'package:flutter/material.dart';
import '../../utils/Colors.dart';

class MedicineCard extends StatelessWidget {
  final String name;
  final String dose;
  final String time;
  final VoidCallback? onSetReminder;
  final bool showDelete; // ← جديد
  final VoidCallback? onDelete; // ← جديد
  const MedicineCard({
    super.key,
    required this.name,
    required this.dose,
    required this.time,
    this.onSetReminder,
    this.showDelete = false, // ← default false
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.medication, color: Colors.red, size: 35),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    )),
                SizedBox(height: height * 0.004),
                Text("$dose",
                    style: TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  Icon(Icons.access_time, size: 15, color: Colors.grey),
                  SizedBox(width: 4),
                  Text(time,
                      style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
              SizedBox(height: 6),
              Row(
                children: [
                  // Mark Taken
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.greenColor,
                      padding: EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      minimumSize: Size(0, 0),
                    ),
                    onPressed: () {},
                    child: Text("Mark Taken",
                        style: TextStyle(color: Colors.white, fontSize: 10)),
                  ),
                  SizedBox(width: 4),
                  // Set Reminder ← جديد
                  if (onSetReminder != null)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        padding: EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        minimumSize: Size(0, 0),
                      ),
                      onPressed: onSetReminder,
                      child: Text("⏰",
                          style: TextStyle(fontSize: 10)),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}