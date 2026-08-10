

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/view_model/auth_cubit.dart';
import '../../features/auth/login/login_screen.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import '../../utils/Colors.dart';
import 'link_assistant_screen.dart';

class TerminatedScreen extends StatefulWidget {
  static const String route = "TerminatedScreen";
  const TerminatedScreen({super.key});

  @override
  State<TerminatedScreen> createState() =>
      _TerminatedScreenState();
}

class _TerminatedScreenState extends State<TerminatedScreen> {
  bool _checkingInvitations = false;
  bool _hasNewInvitation = false;

  @override
  void initState() {
    super.initState();
    _checkForNewInvitations();
  }

  // ← تحقق لو في دعوة جديدة
  Future<void> _checkForNewInvitations() async {
    setState(() => _checkingInvitations = true);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final userDoc = await FirebaseFirestore.instance
          .collection('users').doc(uid).get();
      final email = userDoc.data()?['email'] ?? '';

      final result = await FirebaseFirestore.instance
          .collection('invitations')
          .where('assistantEmail', isEqualTo: email)
          .where('status', isEqualTo: 'pending')
          .get();

      setState(() {
        _hasNewInvitation = result.docs.isNotEmpty;
        _checkingInvitations = false;
      });
    } catch (_) {
      setState(() => _checkingInvitations = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(AppSizes.spaceXXL),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 100, height: 100,
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.person_off_outlined,
                      color: Colors.red, size: 50),
                ),
                AppSpacing.hXX,
                Text("تم إنهاء الصلاحيات",
                    style: TextStyle(
                      fontSize: AppSizes.xl2,
                      fontWeight: FontWeight.bold,
                    )),
                AppSpacing.hMD,
                Text(
                  "تم إلغاء ارتباط حسابك بالطبيب",
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: AppSizes.md,
                    height: 1.6,
                  ),
                  textAlign: TextAlign.center,
                ),
                AppSpacing.hXXL,

                // ← لو في دعوة جديدة
                if (_checkingInvitations)
                  CircularProgressIndicator()
                else if (_hasNewInvitation) ...[
                  Container(
                    padding: AppSpacing.cardPadding,
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                      border: Border.all(
                          color: Colors.green.shade200),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(Icons.mail_outline,
                                color: Colors.green),
                            AppSpacing.wSM,
                            Expanded(
                              child: Text(
                                  "لديك دعوة جديدة من طبيب!",
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold,
                                  )),
                            ),
                          ],
                        ),
                        AppSpacing.hMD,
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(AppSizes.radiusMD)),
                            ),
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        LinkAssistantScreen()),
                              );
                            },
                            child: Text("عرض الدعوة وقبولها",
                                style: TextStyle(
                                    color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppSpacing.hLG,
                ] else ...[
                  // مفيش دعوة جديدة
                  Container(
                    padding: AppSpacing.cardPaddingSM,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                    ),
                    child: Text(
                      "تواصل مع الطبيب لإعادة الإضافة",
                      style: TextStyle(
                          color: Colors.grey, fontSize: AppSizes.md),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  AppSpacing.hMD,
                  // ← زرار تحديث يدوي
                  TextButton.icon(
                    onPressed: _checkForNewInvitations,
                    icon: Icon(Icons.refresh,
                        color: AppColors.blueColor),
                    label: Text("تحقق من دعوات جديدة",
                        style: TextStyle(
                            color: AppColors.blueColor)),
                  ),
                  AppSpacing.hLG,
                ],

                // Logout
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: EdgeInsets.symmetric(
                          vertical: AppSizes.spaceLG),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                    ),
                    onPressed: () async {
                      await context.read<AuthCubit>().logout();
                      if (context.mounted) {
                        Navigator.pushNamedAndRemoveUntil(
                            context,
                            LoginScreen.route,
                                (r) => false);
                      }
                    },
                    child: Text("تسجيل الخروج",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: AppSizes.lg,
                        )),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}