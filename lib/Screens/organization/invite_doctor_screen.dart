// lib/Screens/organization/invite_doctor_screen.dart
//
// مدير المؤسسة يبعت دعوة لدكتور عن طريق إيميله. لاحظ التنبيه صراحة
// عن قيد فايربيز (إيميل واحد = حساب واحد)، عشان الدكتور يعرف من
// البداية إنه محتاج إيميل مختلف عن حسابه الخاص لو عنده واحد.

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/organization/view_model/organization_state.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/dialog_utils.dart';
import 'package:shafy/widget/custom_text_field.dart';
import 'package:shafy/widget/custom_elevated_button.dart';

class InviteDoctorScreen extends StatefulWidget {
  static const String route = "InviteDoctorScreen";
  const InviteDoctorScreen({super.key});

  @override
  State<InviteDoctorScreen> createState() => _InviteDoctorScreenState();
}

class _InviteDoctorScreenState extends State<InviteDoctorScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'InviteDoctorScreen',
      screenClass: 'InviteDoctorScreen',
    );
  }

  final emailController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;

    return BlocListener<OrganizationCubit, OrganizationState>(
      listener: (context, state) {
        if (state is OrganizationLoading) {
          DialogUtils.showLoading(context: context, message: "جاري إرسال الدعوة...");
        } else {
          DialogUtils.hideLoading(context);
        }
        if (state is OrganizationActionSuccess) {
          Navigator.pop(context);
        }
        if (state is OrganizationError) {
          DialogUtils.showMessage(
            context: context,
            message: state.message,
            title: "خطأ",
            posActionName: "حسناً",
          );
        }
      },
      child: SafeArea(
        child: Scaffold(
          appBar: AppBar(
            backgroundColor: AppColors.blueColor,
            iconTheme: const IconThemeData(color: Colors.white),
            centerTitle: true,
            title: Text("دعوة دكتور", style: AppStyles.semi20white),
          ),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSpacing.hXX,
                Container(
                  padding: AppSpacing.cardPaddingSM,
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.orange.shade700, size: AppSizes.iconSM),
                      AppSpacing.wSM,
                      Expanded(
                        child: Text(
                          "لو الدكتور عنده حساب شخصي في قُرب بالفعل، "
                              "لازم يسجل حساب المؤسسة بإيميل مختلف عن حسابه الشخصي.",
                          style: TextStyle(color: Colors.orange.shade700, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                AppSpacing.hXL,
                Text("عيادة: ${args['clinicName']}", style: AppStyles.semi16black),
                Text("${args['branchName']} — ${args['organizationName']}",
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                AppSpacing.hXL,
                CustomTextField(
                  borderColor: AppColors.greyColor,
                  controller: emailController,
                  hintText: "email@example.com",
                  labelText: "إيميل الدكتور",
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: const Icon(Icons.email_outlined, color: AppColors.greyColor),
                  labelStyle: const TextStyle(color: AppColors.greyColor),
                ),
                AppSpacing.hXX,
                CustomElevatedButton(
                  colorborder: AppColors.whiteColor,
                  text: "إرسال الدعوة",
                  backgroundColor: AppColors.blueColor,
                  onbuttonClicked: () {
                    if (emailController.text.trim().isEmpty) {
                      DialogUtils.showMessage(
                        context: context,
                        message: "من فضلك ادخل الإيميل",
                        title: "تنبيه",
                        posActionName: "حسناً",
                      );
                      return;
                    }
                    context.read<OrganizationCubit>().inviteDoctor(
                      organizationId: args['organizationId'],
                      organizationName: args['organizationName'],
                      branchId: args['branchId'],
                      branchName: args['branchName'],
                      clinicId: args['clinicId'],
                      clinicName: args['clinicName'],
                      targetEmail: emailController.text.trim(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}