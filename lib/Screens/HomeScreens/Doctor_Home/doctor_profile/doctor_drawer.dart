// core/widgets/patient_drawer.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/auth/login/login_screen.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import '../../../../utils/Colors.dart';
import 'doctor_profile_screen.dart';

// DoctorDrawer
class DoctorDrawer extends StatefulWidget {
  static const String route = "DoctorDrawer";
  const DoctorDrawer({super.key});

  @override
  State<DoctorDrawer> createState() => _DoctorDrawerState();
}

class _DoctorDrawerState extends State<DoctorDrawer> {
  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthCubit>().currentUser;

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: AppColors.blueColor),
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
                      ? Icon(Icons.medical_services_outlined,
                      color: AppColors.blueColor, size: 35)
                      : null,
                ),
                SizedBox(height: 8),
                Text(
                    "Dr. ${user?.name ?? ''}",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    )),
                Text(
                    user?.specialization ?? '',
                    style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          ListTile(
            leading: Icon(Icons.medical_services_outlined,
                color: AppColors.blueColor),
            title: Text("Profile / الملف الشخصي"),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, DoctorProfileScreen.route);
            },
          ),
          Divider(),
          ListTile(
            leading: Icon(Icons.logout, color: Colors.red),
            title: Text("Logout / تسجيل الخروج",
                style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.pop(context);
              await context.read<AuthCubit>().logout();
              if (context.mounted) {
                Navigator.pushNamedAndRemoveUntil(
                    context, LoginScreen.route, (route) => false);
              }
            },
          ),
        ],
      ),
    );
  }
}

