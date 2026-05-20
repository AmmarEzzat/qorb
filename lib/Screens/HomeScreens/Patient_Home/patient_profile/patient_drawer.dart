// core/widgets/patient_drawer.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_profile/patient_profile_screen.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import '../../../../features/auth/login/login_screen.dart';
import '../../../../utils/Colors.dart';
import '../../../notification/notification_screen.dart';


class PatientDrawer extends StatelessWidget {
  static const String route ="PatientDrawer";

  const PatientDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: AppColors.greenColor,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person,
                      color: AppColors.greenColor, size: 35),
                ),
                SizedBox(height: 8),
                Text("Ammar Ezzat",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    )),
                Text("@marzt",
                    style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),

          // Profile
          ListTile(
            leading: Icon(Icons.person_outline,
                color: AppColors.greenColor),
            title: Text("Profile / الملف الشخصي"),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, PatientProfileScreen.route);
            },
          ),

          // Notifications
          ListTile(
            leading: Icon(Icons.notifications_outlined,
                color: AppColors.greenColor),
            title: Text("Notifications / الإشعارات"),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, NotificationsScreen.route);
            },
          ),

          Divider(),

          // Logout
          ListTile(
            leading: Icon(Icons.logout, color: Colors.red),
            title: Text("Logout / تسجيل الخروج",
                style: TextStyle(color: Colors.red)),
            onTap: () {
              context.read<AuthCubit>().logout();
              Navigator.pushReplacementNamed(context, LoginScreen.route);
            },
          ),
        ],
      ),
    );
  }
}