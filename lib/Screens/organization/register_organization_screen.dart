// lib/Screens/organization/register_organization_screen.dart
//
// تتفتح بعد ما مدير المؤسسة يعمل حساب عادي (email/password) ويختار
// role = 'organization_admin' من شاشة اختيار الدور — بنفس منطق
// CompleteProfileScreen الموجودة، دي فعليًا "استكمال بروفايل" لكن
// لدور المؤسسة بدل دكتور/مريض.

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/organization/organization_home_screen.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/organization/view_model/organization_state.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/dialog_utils.dart';
import 'package:shafy/widget/custom_text_field.dart';
import 'package:shafy/widget/custom_elevated_button.dart';

class RegisterOrganizationScreen extends StatefulWidget {
  static const String route = "RegisterOrganizationScreen";
  const RegisterOrganizationScreen({super.key});

  @override
  State<RegisterOrganizationScreen> createState() =>
      _RegisterOrganizationScreenState();
}

class _RegisterOrganizationScreenState
    extends State<RegisterOrganizationScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'RegisterOrganizationScreen',
      screenClass: 'RegisterOrganizationScreen',
    );
  }

  final nameController = TextEditingController();
  bool _isNavigating = false; // ✅ مفتاح أمان لمنع اللودينج المتكرر أثناء الانتقال

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<OrganizationCubit, OrganizationState>(
      listenWhen: (previous, current) {
        // لو بدأنا عملية الانتقال بالفعل، نرفض أي تحديثات تانية من الـ Cubit
        // عشان لودينج الهوم سكرين ميفعلش لودينج هنا بالخطأ.
        if (_isNavigating) return false;
        return true;
      },
      listener: (context, state) {
        debugPrint("========== ORGANIZATION STATE ==========");
        debugPrint("STATE: ${state.runtimeType}");

        if (state is OrganizationLoading) {
          DialogUtils.showLoading(
            context: context,
            message: "جاري الإنشاء...",
          );
          return;
        }

        if (state is OrganizationLoaded) {
          _isNavigating = true; // نمنع أي لودينج تاني يظهر من الشاشة دي
          DialogUtils.hideLoading(context);

          Navigator.pushNamedAndRemoveUntil(
            context,
            OrganizationHomeScreen.route,
                (r) => false,
          );
          return;
        }

        if (state is OrganizationError) {
          DialogUtils.hideLoading(context);
          DialogUtils.showMessage(
            context: context,
            message: state.message,
            title: "خطأ",
            posActionName: "حسناً",
          );
          return;
        }
      },
      child: SafeArea(
        child: Scaffold(
          appBar: AppBar(
            backgroundColor: AppColors.blueColor,
            iconTheme: const IconThemeData(color: Colors.white),
            centerTitle: true,
            title: Text("بيانات المؤسسة", style: AppStyles.semi20white),
          ),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSpacing.hXX,
                Text(
                  "اسم المؤسسة (مستشفى أو مجموعة عيادات)",
                  style: AppStyles.semi16black,
                ),
                AppSpacing.hMD,
                CustomTextField(
                  borderColor: AppColors.greyColor,
                  controller: nameController,
                  keyboardType: TextInputType.name,
                  hintText: "مثال: مستشفى نسائم",
                  labelText: "اسم المؤسسة",
                  prefixIcon: const Icon(Icons.local_hospital_outlined,
                      color: AppColors.greyColor),
                  labelStyle: const TextStyle(color: AppColors.greyColor),
                ),
                AppSpacing.hXX,
                CustomElevatedButton(
                  colorborder: AppColors.whiteColor,
                  text: "متابعة",
                  backgroundColor: AppColors.blueColor,
                  onbuttonClicked: () {
                    if (nameController.text.trim().isEmpty) {
                      DialogUtils.showMessage(
                        context: context,
                        message: "من فضلك ادخل اسم المؤسسة",
                        title: "تنبيه",
                        posActionName: "حسناً",
                      );
                      return;
                    }
                    context
                        .read<OrganizationCubit>()
                        .createOrganization(name: nameController.text.trim());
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