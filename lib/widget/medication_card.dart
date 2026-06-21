import 'package:flutter/material.dart';
import '../utils/Colors.dart';

class MedicineCard extends StatelessWidget {
  final String name;
  final String dose;
  final String time;
  final bool isTaken;
  final String? ownerName; // ← لو لفرد الأسرة
  final VoidCallback? onMarkTaken;
  final VoidCallback? onSetReminder;
  final VoidCallback? onCancelReminder;
  final bool hasReminder;

  const MedicineCard({
    super.key,
    required this.name,
    required this.dose,
    required this.time,
    this.isTaken = false,
    this.ownerName,
    this.onMarkTaken,
    this.onSetReminder,
    this.onCancelReminder,
    this.hasReminder = false,
  });

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    return Opacity(
      opacity: isTaken ? 0.6 : 1.0,
      child: Container(
        margin: EdgeInsets.only(bottom: 12),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isTaken ? Colors.green.shade50 : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: isTaken
              ? Border.all(color: Colors.green.shade200)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isTaken
                        ? Colors.green.shade50
                        : Colors.red.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isTaken ? Icons.check_circle : Icons.medication,
                    color: isTaken ? Colors.green : Colors.red,
                    size: 28,
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(name,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  decoration: isTaken
                                      ? TextDecoration.lineThrough
                                      : null,
                                )),
                          ),
                          // Owner Badge
                          if (ownerName != null)
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.purple.shade50,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text("لـ $ownerName",
                                  style: TextStyle(
                                    color: Colors.purple,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  )),
                            ),
                        ],
                      ),
                      SizedBox(height: 2),
                      Text(dose,
                          style: TextStyle(
                              color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),

            SizedBox(height: 8),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Time
                Row(
                  children: [
                    Icon(Icons.access_time,
                        size: 13, color: Colors.grey),
                    SizedBox(width: 4),
                    Text(time,
                        style: TextStyle(
                            color: Colors.grey, fontSize: 12)),
                  ],
                ),

                Row(
                  children: [
                    // Reminder Button
                    if (!isTaken)
                      GestureDetector(
                        onTap: hasReminder
                            ? onCancelReminder
                            : onSetReminder,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: hasReminder
                                ? Colors.red.shade50
                                : Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                              hasReminder ? "إلغاء ⏰" : "تذكير ⏰",
                              style: TextStyle(
                                color: hasReminder
                                    ? Colors.red : Colors.orange,
                                fontSize: 11,
                              )),
                        ),
                      ),

                    SizedBox(width: 8),

                    // Mark Taken Button
                    isTaken
                        ? Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text("تم ✓",
                          style: TextStyle(
                            color: Colors.green,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          )),
                    )
                        : GestureDetector(
                      onTap: onMarkTaken,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.greenColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text("تم",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            )),
                      ),
                    ),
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