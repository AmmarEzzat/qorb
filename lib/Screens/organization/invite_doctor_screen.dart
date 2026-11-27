// lib/Screens/organization/invite_doctor_screen.dart
//
// مدير المؤسسة يبعت دعوة لدكتور عن طريق إيميله، ويحدد في نفس الشاشة
// سعر الكشف وأيام الشغل والمواعيد. الدكتور بيشوفها ويقبل بيها، ومبيعدّلش فيها.

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/organization/widget/assignment_terms_form.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/organization/view_model/organization_state.dart';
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
  final emailController = TextEditingController();
  final AssignmentTerms _terms = AssignmentTerms();

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'InviteDoctorScreen',
      screenClass: 'InviteDoctorScreen',
    );
  }

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  void _send(Map<String, dynamic> args) {
    final email = emailController.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      DialogUtils.showMessage(
        context: context,
        message: "من فضلك ادخل إيميل صحيح",
        title: "تنبيه",
        posActionName: "حسناً",
      );
      return;
    }

    final err = _terms.validate();
    if (err != null) {
      DialogUtils.showMessage(
        context: context,
        message: err,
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
      targetEmail: email,
      consultationFee: _terms.consultationFee,
      followUpFee: _terms.followUpFee,
      workingDays: List<String>.from(_terms.workingDays),
      startTime: _terms.startTime,
      endTime: _terms.endTime,
      appointmentDuration: _terms.appointmentDuration,
    );
  }

  Widget _card({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    margin: const EdgeInsets.only(bottom: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final args =
    ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;

    return BlocListener<OrganizationCubit, OrganizationState>(
      listener: (context, state) {
        if (state is OrganizationLoading) {
          DialogUtils.showLoading(
              context: context, message: "جاري إرسال الدعوة...");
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
          backgroundColor: const Color(0xFFF4F6F8),
          appBar: AppBar(
            backgroundColor: AppColors.blueColor,
            iconTheme: const IconThemeData(color: Colors.white),
            centerTitle: true,
            title: Text("دعوة دكتور", style: AppStyles.semi20white),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          color: Colors.orange.shade700, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "لو الدكتور عنده حساب شخصي في قُرب بالفعل، لازم يسجل "
                              "حساب المؤسسة بإيميل مختلف عن حسابه الشخصي.",
                          style: TextStyle(
                              color: Colors.orange.shade700, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),

                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("عيادة: ${args['clinicName']}",
                          style: AppStyles.semi16black),
                      const SizedBox(height: 2),
                      Text("${args['branchName']} — ${args['organizationName']}",
                          style: TextStyle(
                              color: Colors.grey.shade600, fontSize: 13)),
                      const SizedBox(height: 16),
                      CustomTextField(
                        borderColor: AppColors.greyColor,
                        controller: emailController,
                        hintText: "email@example.com",
                        labelText: "إيميل الدكتور",
                        keyboardType: TextInputType.emailAddress,
                        prefixIcon: const Icon(Icons.email_outlined,
                            color: AppColors.greyColor),
                        labelStyle:
                        const TextStyle(color: AppColors.greyColor),
                      ),
                    ],
                  ),
                ),

                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.tune_rounded,
                              color: AppColors.blueColor, size: 20),
                          const SizedBox(width: 8),
                          const Text('شروط الشغل (تحددها المؤسسة)',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 15)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'السعر والمواعيد دي هتظهر للمرضى، والدكتور مش هيقدر يغيّرها.',
                        style: TextStyle(
                            color: Colors.grey.shade600, fontSize: 12),
                      ),
                      const SizedBox(height: 14),
                      AssignmentTermsForm(terms: _terms),
                    ],
                  ),
                ),

                const SizedBox(height: 6),
                CustomElevatedButton(
                  colorborder: AppColors.whiteColor,
                  text: "إرسال الدعوة",
                  backgroundColor: AppColors.blueColor,
                  onbuttonClicked: () => _send(args),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}