// lib/Screens/organization/organization_drawer.dart
//
// نفس فكرة DoctorDrawer/PatientDrawer الموجودين في المشروع، بس لدور
// مدير المؤسسة: تنقل بين شاشات المؤسسة + تسجيل الخروج.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/organization/organization_appointments_screen.dart';
import 'package:shafy/Screens/organization/organization_docrors_screen.dart';
import 'package:shafy/Screens/organization/organization_sent_invitations_screen.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/auth/login/login_screen.dart';
import 'package:shafy/Screens/organization/organization_home_screen.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';

class OrganizationDrawer extends StatelessWidget {
  final String organizationName;
  const OrganizationDrawer({super.key, required this.organizationName});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: AppSpacing.cardPadding,
              color: AppColors.blueColor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.local_hospital_outlined,
                        color: AppColors.blueColor, size: 28),
                  ),
                  AppSpacing.hMD,
                  Text(organizationName,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const Text("لوحة تحكم المؤسسة",
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            ),
            AppSpacing.hMD,
            ListTile(
              leading: Icon(Icons.dashboard_outlined, color: AppColors.blueColor),
              title: const Text("الرئيسية والفروع"),
              onTap: () {
                Navigator.pushNamedAndRemoveUntil(
                    context, OrganizationHomeScreen.route, (r) => false);
              },
            ),
            ListTile(
              leading: Icon(Icons.people_alt_outlined, color: AppColors.blueColor),
              title: const Text("كل الدكاترة"),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, OrganizationDoctorsScreen.route);
              },
            ),
            ListTile(
              leading: Icon(Icons.event_note_outlined, color: AppColors.blueColor),
              title: const Text("كل المواعيد"),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, OrganizationAppointmentsScreen.route);
              },
            ),
            ListTile(
              leading: Icon(Icons.mail_outline, color: AppColors.blueColor),
              title: const Text("الدعوات المرسلة"),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, OrganizationSentInvitationsScreen.route);
              },
            ),
            const Spacer(),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text("تسجيل الخروج", style: TextStyle(color: Colors.red)),
              onTap: () async {
                await context.read<AuthCubit>().logout();
                if (context.mounted) {
                  Navigator.pushNamedAndRemoveUntil(
                      context, LoginScreen.route, (r) => false);
                }
              },
            ),
            AppSpacing.hMD,
          ],
        ),
      ),
    );
  }
}