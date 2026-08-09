// core/widgets/patient_drawer.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_list_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_profile/patient_appointment_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_profile/patient_profile_screen.dart';
import 'package:shafy/Screens/family/manage_family_screen.dart';
import 'package:shafy/Screens/medical_profile/medical_profile_setup_screen.dart';
import 'package:shafy/Screens/medicine_reminders/medicine_reminder_screen.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import '../../../../features/auth/login/login_screen.dart';
import '../../../../utils/Colors.dart';
import '../../../notification/notification_screen.dart';

class PatientDrawer extends StatefulWidget {
  static const String route = "PatientDrawer";
  const PatientDrawer({super.key});

  @override
  State<PatientDrawer> createState() => _PatientDrawerState();
}

class _PatientDrawerState extends State<PatientDrawer> {
  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthCubit>().currentUser;

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: AppColors.greenColor),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white,
                  backgroundImage: user?.photoUrl != null
                      ? NetworkImage(user!.photoUrl!) as ImageProvider
                      : null,
                  child: user?.photoUrl == null
                      ? Icon(
                          Icons.person,
                          color: AppColors.greenColor,
                          size: 35,
                        )
                      : null,
                ),
                SizedBox(height: 8),
                Text(
                  user?.name ?? '',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  "@${user?.username ?? ''}",
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          ListTile(
            leading: Icon(Icons.person_outline, color: AppColors.greenColor),
            title: Text("Profile / الملف الشخصي"),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, PatientProfileScreen.route);
            },
          ),
          ListTile(
            leading: Icon(Icons.alarm, color: AppColors.greenColor),
            title: Text("تذكيرات الأدوية"),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, MedicineReminderScreen.route);
            },
          ),
          ListTile(
            leading: Icon(
              Icons.local_hospital_outlined,
              color: AppColors.greenColor,
            ),
            title: Text("أطباء شافي"),
            subtitle: Text(
              "تصفح الأطباء واحجز موعد",
              style: TextStyle(fontSize: 11),
            ),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, DoctorsListScreen.route);
            },
          ),
          ListTile(
            leading: Icon(Icons.calendar_today, color: AppColors.greenColor),
            title: Text("مواعيدي"),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, PatientAppointmentsScreen.route);
            },
          ),
          ListTile(
            leading: Icon(
              Icons.medical_information_outlined,
              color: AppColors.greenColor,
            ),
            title: Text("الملف الطبي"),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, MedicalProfileSetupScreen.route);
            },
          ),
          ListTile(
            leading: Icon(Icons.family_restroom, color: AppColors.greenColor),
            title: Text("إدارة الأسرة"),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, ManageFamilyScreen.route);
            },
          ),
          ListTile(
            leading: Icon(
              Icons.notifications_outlined,
              color: AppColors.greenColor,
            ),
            title: Text("Notifications / الإشعارات"),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, NotificationsScreen.route);
            },
          ),
          Divider(),
          ListTile(
            leading: Icon(Icons.logout, color: Colors.red),
            title: Text(
              "Logout / تسجيل الخروج",
              style: TextStyle(color: Colors.red),
            ),
            onTap: () async {
              Navigator.pop(context);
              await context.read<AuthCubit>().logout();
              if (context.mounted) {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  LoginScreen.route,
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
