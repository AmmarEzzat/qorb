// core/widgets/patient_drawer.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_appointment_screen.dart';
import 'package:shafy/Screens/SharedPrescriptions/SharedPrescriptionsScreen.dart';
import 'package:shafy/Screens/assistant/assistant_management_screen.dart';
import 'package:shafy/Screens/assistant/today_queue_screen.dart';
import 'package:shafy/Screens/clinics/manage_clinics_screen.dart';
import 'package:shafy/Screens/legal_screen.dart';
import 'package:shafy/features/auth/login/login_screen.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/auth_state.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import '../../../../utils/Colors.dart';
import '../../../appointments/doctor_schedule_screen.dart';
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
    AppLocalizations l10n = AppLocalizations.of(context)!;
    final user = context.read<AuthCubit>().currentUser;

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: AppColors.blueColor),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BlocBuilder<AuthCubit, AuthState>(
                  builder: (context, state) {
                    final user = context.read<AuthCubit>().currentUser;
                    return CircleAvatar(
                      radius: AppSizes.avatarSM,
                      backgroundColor: Colors.white,
                      backgroundImage: user?.photoUrl != null
                          ? NetworkImage(user!.photoUrl!) as ImageProvider
                          : null,
                      child: user?.photoUrl == null
                          ? Icon(
                              Icons.medical_services_outlined,
                              color: AppColors.blueColor,
                              size: AppSizes.iconLG,
                            )
                          : null,
                    );
                  },
                ),
                AppSpacing.hSM,
                BlocBuilder<AuthCubit, AuthState>(
                  builder: (context, state) {
                    final user = context.read<AuthCubit>().currentUser;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Dr. ${user?.name ?? ''}",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: AppSizes.lg,
                          ),
                        ),
                        Text(
                          user?.specialization ?? '',
                          style: TextStyle(color: Colors.white70, fontSize: AppSizes.sm),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          ListTile(
            leading: Icon(
              Icons.medical_services_outlined,
              color: AppColors.blueColor,
            ),
            title: Text(l10n.profile),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, DoctorProfileScreen.route);
            },
          ),
          Divider(),
          // دكتور مستقل: عياداته
          if (user?.organizationId == null || user!.organizationId!.isEmpty)
            ListTile(
              leading: Icon(Icons.local_hospital_outlined,
                  color: AppColors.blueColor),
              title: const Text('عياداتي'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, ManageClinicsScreen.route);
              },
            ),
          ListTile(
            leading: Icon(Icons.people_outline, color: AppColors.blueColor),
            title: Text(l10n.myAssistants),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, AssistantsManagementScreen.route);
            },
          ),
          ListTile(
            leading: Icon(Icons.queue_outlined, color: AppColors.blueColor),
            title: Text("قائمة الانتظار اليوم"),
            onTap: () {
              Navigator.pop(context);
              final uid = context.read<AuthCubit>().currentUser?.uid ?? '';
              Navigator.pushNamed(
                context,
                TodayQueueScreen.route,
                arguments: uid,
              );
            },
          ),
          ListTile(
            leading: Icon(Icons.event_note, color: AppColors.blueColor),
            title: Text(l10n.appointments),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, DoctorAppointmentsScreen.route);
            },
          ),
          // ListTile(
          //   leading: Icon(
          //     Icons.medical_services_outlined,
          //     color: AppColors.blueColor,
          //   ),
          //   title: Text("Shared Prescription"),
          //   onTap: () {
          //     Navigator.pop(context);
          //     Navigator.pushNamed(context, SharedPrescriptionsScreen.route);
          //   },
          // ),
          ListTile(
            leading: Icon(Icons.privacy_tip_outlined, color: AppColors.blueColor),
            title: const Text('الخصوصية والشروط'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, LegalScreen.route);
            },
          ),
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
