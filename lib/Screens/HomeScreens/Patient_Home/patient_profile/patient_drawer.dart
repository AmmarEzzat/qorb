// core/widgets/patient_drawer.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_list_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_profile/patient_appointment_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_profile/patient_profile_screen.dart';
import 'package:shafy/Screens/family/manage_family_screen.dart';
import 'package:shafy/Screens/legal_screen.dart';
import 'package:shafy/Screens/medical_profile/medical_profile_setup_screen.dart';
import 'package:shafy/Screens/medicine_reminders/medicine_reminder_screen.dart';
import 'package:shafy/Screens/vital_signs/vital_signs_screen.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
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
    AppLocalizations  l10n = AppLocalizations.of(context)!;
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
                  radius: AppSizes.avatarSM,
                  backgroundColor: Colors.white,
                  backgroundImage: user?.photoUrl != null
                      ? NetworkImage(user!.photoUrl!) as ImageProvider
                      : null,
                  child: user?.photoUrl == null
                      ? Icon(
                          Icons.person,
                          color: AppColors.greenColor,
                          size: AppSizes.iconXL,
                        )
                      : null,
                ),
                AppSpacing.hSM,
                Text(
                  user?.name ?? '',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: AppSizes.lg,
                  ),
                ),
                Text(
                  "@${user?.username ?? ''}",
                  style: TextStyle(color: Colors.white70, fontSize: AppSizes.md),
                ),
              ],
            ),
          ),
          ListTile(
            leading: Icon(Icons.person_outline, color: AppColors.greenColor),
            title: Text(l10n.profile),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, PatientProfileScreen.route);
            },
          ),
          ListTile(
            leading: Icon(Icons.alarm, color: AppColors.greenColor),
            title: Text(l10n.medicineReminders),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, MedicineReminderScreen.route);
            },
          ),
          ListTile(
            leading: Icon(Icons.monitor_heart_outlined,
                color: AppColors.greenColor),
            title: Text(l10n.myhealthmeasurements),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, VitalSignsScreen.route);
            },
          ),

          ListTile(
            leading: Icon(
              Icons.local_hospital_outlined,
              color: AppColors.greenColor,
            ),
            title: Text(l10n.qorbdoctors),
            subtitle: Text(
              l10n.browsedoctorsandbookanappointment,
              style: TextStyle(fontSize: AppSizes.xs),
            ),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, DoctorsListScreen.route);
            },
          ),
          ListTile(
            leading: Icon(Icons.calendar_today, color: AppColors.greenColor),
            title: Text(l10n.myAppointments),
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
            title: Text(l10n.medicalProfile),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, MedicalProfileSetupScreen.route);
            },
          ),
          ListTile(
            leading: Icon(Icons.family_restroom, color: AppColors.greenColor),
            title: Text(l10n.familyManagement),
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
            title: Text(l10n.notifications),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, NotificationsScreen.route);
            },
          ),
          Divider(),
          ListTile(
            leading: Icon(Icons.privacy_tip_outlined, color: AppColors.blueColor),
            title: const Text('الخصوصية والشروط'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, LegalScreen.route);
            },
          ),
          Divider(),
          ListTile(
            leading: Icon(Icons.logout, color: Colors.red),
            title: Text(
             l10n.logout,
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
