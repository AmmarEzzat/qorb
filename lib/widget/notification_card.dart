import 'package:flutter/material.dart';

import '../utils/Colors.dart';

class NotificationCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String titleAr;
  final String subtitle;
  final String time;
  final bool isUnread;
  final bool showMarkTaken;

  const NotificationCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.titleAr,
    required this.subtitle,
    required this.time,
    required this.isUnread,
    required this.showMarkTaken,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              SizedBox(width: 12),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        )),
                    Text(titleAr,
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        )),
                    SizedBox(height: 4),
                    Text(subtitle,
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        )),
                    SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.access_time,
                            size: 11, color: Colors.grey),
                        SizedBox(width: 4),
                        Text(time,
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 11,
                            )),
                      ],
                    ),
                  ],
                ),
              ),

              // Unread Dot
              if (isUnread)
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.blueColor,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),

          // Mark as Taken Button
          if (showMarkTaken) ...[
            SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.greenColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: Icon(Icons.check_circle_outline,
                    color: Colors.white, size: 16),
                label: Text("Mark as Taken",
                    style: TextStyle(color: Colors.white)),
                onPressed: () {},
              ),
            ),
          ],
        ],
      ),
    );
  }
}