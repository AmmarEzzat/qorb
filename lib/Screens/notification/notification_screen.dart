import 'package:flutter/material.dart';
import '../../../utils/Colors.dart';
import '../../../utils/app_Styles.dart';
import '../../widget/notification_card.dart';

class NotificationsScreen extends StatelessWidget {
  static const String route = "NotificationsScreen";

  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: AppColors.greenColor,
          iconTheme: IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Column(
            children: [
              Text("Notifications", style: AppStyles.semi20white),
              Text("الإشعارات", style: AppStyles.w800white),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {},
              child: Text(
                "Mark all read",
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            // Unread Count
            Container(
              width: double.infinity,
              margin: EdgeInsets.all(16),
              padding: EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                "You have 3 unread notifications",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.blueColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            // Notifications List
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: 16),
                children: [
                  // Medicine Notification
                  NotificationCard(
                    icon: Icons.medication_outlined,
                    iconColor: AppColors.greenColor,
                    title: "Time to take Paracetamol",
                    titleAr: "موعد تناول الباراسيتامول",
                    subtitle: "500mg - After meal",
                    time: "10 minutes ago",
                    isUnread: true,
                    showMarkTaken: true,
                  ),

                  // Appointment Notification
                  NotificationCard(
                    icon: Icons.calendar_today_outlined,
                    iconColor: Colors.blue,
                    title: "Upcoming Appointment",
                    titleAr: "موعد قادم",
                    subtitle: "Dr. Ahmed - Tomorrow at 10:00 AM",
                    time: "2 hours ago",
                    isUnread: true,
                    showMarkTaken: false,
                  ),

                  // Medicine Notification
                  NotificationCard(
                    icon: Icons.medication_outlined,
                    iconColor: AppColors.greenColor,
                    title: "Time to take Amoxicillin",
                    titleAr: "موعد تناول الأموكسيسيلين",
                    subtitle: "250mg - Before meal",
                    time: "4 hours ago",
                    isUnread: true,
                    showMarkTaken: true,
                  ),

                  // New Record Notification
                  NotificationCard(
                    icon: Icons.description_outlined,
                    iconColor: Colors.orange,
                    title: "New Medical Record",
                    titleAr: "سجل طبي جديد",
                    subtitle: "Dr. Sara added a new prescription",
                    time: "1 day ago",
                    isUnread: false,
                    showMarkTaken: false,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


