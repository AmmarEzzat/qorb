import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/assistant/link_assistant_screen.dart';
import 'package:shafy/Screens/organization/register_organization_screen.dart';
import 'package:shafy/Screens/organization/doctor_organization_invitations_screen.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/auth_state.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';

import '../../utils/Colors.dart';
import '../../utils/app_Styles.dart';
import '../../widget/custom_card.dart';
import '../Complete_Profile/complete_profile_screen.dart';

class SelectedRoleScreen extends StatefulWidget {
  static String route = "SelectedRoleScreen";

  SelectedRoleScreen({super.key});

  @override
  State<SelectedRoleScreen> createState() => _SelectedRoleScreenState();
}

class _SelectedRoleScreenState extends State<SelectedRoleScreen> {
  int selectedIndex = -1;

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return BlocListener<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthSuccess &&
            (state.role == 'doctor' || state.role == 'patient')) {
          // ✅ addPostFrameCallback يضمن إن الـ build خلص قبل الـ navigation
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return; // ← الإصلاح: منع الكراش لو الـ Widget اتشال قبل ما الـ Callback ينفذ
            Navigator.pushNamedAndRemoveUntil(
              context,
              CompleteProfileScreen.route,
                  (r) => false,
              arguments: state.role,
            );
          });
        }

        // مؤسسة طبية: مالهاش شاشة "استكمال بروفايل" زي دكتور/مريض —
        // بتودي مباشرة لشاشة إدخال اسم المؤسسة نفسها.
        if (state is AuthSuccess && state.role == 'organization_admin') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return; // ← نفس الإصلاح هنا
            Navigator.pushNamedAndRemoveUntil(
              context,
              RegisterOrganizationScreen.route,
                  (r) => false,
            );
          });
        }

        if (state is AuthError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message)),
          );
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSizes.w(6)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(height: AppSizes.h(12)),
                Text("Select Your Role",
                    style: AppStyles.semi16black.copyWith(fontSize: AppSizes.xl3)),
                AppSpacing.hSM,
                Text("اختر دورك",
                    style: AppStyles.w800grey.copyWith(fontSize: AppSizes.xl4)),
                AppSpacing.hSM,
                Text(
                  "Choose How You Want To use The App ",
                  style: AppStyles.w800grey.copyWith(fontSize: AppSizes.lg),
                ),
                AppSpacing.hXL,

                RoleCard(
                  title: "Doctor",
                  titleAr: "طبيب",
                  subtitle: "Manage patients and prescriptions",
                  icon: Icons.medical_services_outlined,
                  iconColor: AppColors.blueColor,
                  isSelected: selectedIndex == 0,
                  onTap: () {
                    setState(() => selectedIndex = 0);
                    context.read<AuthCubit>().saveRole('doctor');
                  },
                ),

                AppSpacing.hSM,

                RoleCard(
                  title: "Patient",
                  titleAr: "مريض",
                  subtitle: "View records and reminders",
                  icon: Icons.person_outline,
                  iconColor: AppColors.greenColor,
                  isSelected: selectedIndex == 1,
                  onTap: () {
                    setState(() => selectedIndex = 1);
                    context.read<AuthCubit>().saveRole('patient');
                  },
                ),

                AppSpacing.hSM,

                // ← جديد: مؤسسة طبية / مستشفى / مجموعة عيادات
                RoleCard(
                  title: "Medical Organization",
                  titleAr: "مؤسسة طبية",
                  subtitle: "مستشفى أو مجموعة عيادات",
                  icon: Icons.local_hospital_outlined,
                  iconColor: Colors.teal,
                  isSelected: selectedIndex == 2,
                  onTap: () {
                    setState(() => selectedIndex = 2);
                    context.read<AuthCubit>().saveRole('organization_admin');
                  },
                ),

                AppSpacing.hSM,
                GestureDetector(
                  onTap: () {

                    Navigator.pushNamed(
                        context, LinkAssistantScreen.route);
                  },
                  child: Container(
                    margin: EdgeInsets.only(bottom: AppSizes.spaceLG),
                    padding: EdgeInsets.all(AppSizes.spaceXL),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                      border: Border.all(color: Colors.purple.shade200),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: AppSpacing.cardPaddingSM,
                          decoration: BoxDecoration(
                            color: Colors.purple.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                          ),
                          child: Icon(Icons.support_agent_outlined,
                              color: Colors.purple, size: AppSizes.iconLG),
                        ),
                        AppSpacing.wLG,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("أسيستنت / سكرتير",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: AppSizes.lg,
                                  )),
                              Text("Assistant",
                                  style: TextStyle(
                                    color: Colors.purple,
                                    fontSize: AppSizes.md,
                                  )),
                              AppSpacing.hXS,
                              Text(
                                  "تمت دعوتك من قِبل طبيب",
                                  style: TextStyle(
                                      color: Colors.grey, fontSize: AppSizes.sm)),
                            ],
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios,
                            color: Colors.purple, size: AppSizes.iconSM),
                      ],
                    ),
                  ),
                ),

                AppSpacing.hSM,

                // ← جديد: نفس فكرة كارت الأسيستنت بالظبط، بس لدكتور
                // مدعو من مؤسسة طبية. بيوديه مباشرة لشاشة الدعوات من
                // غير ما يمر على "اختار دورك" العادي، لأن قبول الدعوة
                // نفسه هو اللي هيحط role:'doctor' على حسابه.
                GestureDetector(
                  onTap: () {
                    Navigator.pushNamed(
                        context, DoctorOrganizationInvitationsScreen.route);
                  },
                  child: Container(
                    margin: EdgeInsets.only(bottom: AppSizes.spaceLG),
                    padding: EdgeInsets.all(AppSizes.spaceXL),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                      border: Border.all(color: Colors.indigo.shade200),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: AppSpacing.cardPaddingSM,
                          decoration: BoxDecoration(
                            color: Colors.indigo.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                          ),
                          child: Icon(Icons.local_hospital_outlined,
                              color: Colors.indigo, size: AppSizes.iconLG),
                        ),
                        AppSpacing.wLG,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("دكتور في مؤسسة طبية",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: AppSizes.lg,
                                  )),
                              Text("Organization Doctor",
                                  style: TextStyle(
                                    color: Colors.indigo,
                                    fontSize: AppSizes.md,
                                  )),
                              AppSpacing.hXS,
                              Text(
                                  "تمت دعوتك من قِبل مستشفى أو مركز طبي",
                                  style: TextStyle(
                                      color: Colors.grey, fontSize: AppSizes.sm)),
                            ],
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios,
                            color: Colors.indigo, size: AppSizes.iconSM),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: AppSizes.h(4)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}