import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:shafy/Screens/legal_screen.dart';
import 'package:shafy/l10n/app_localizations.dart';

import '../../../Screens/Selected_Role/selected_role_screen.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import '../../../utils/Colors.dart';
import '../../../utils/app_Styles.dart';
import '../../../widget/custom_elevated_button.dart';
import '../../../widget/custom_text_field.dart';
import 'BuildRegisterButton.dart';



class RegisterScreen extends StatefulWidget {
  static  String route = "RegisterScreen";

  RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'RegisterScreen',
      screenClass: 'RegisterScreen',
    );
  }

  final nameController = TextEditingController();
  AppLocalizations get l10n => AppLocalizations.of(context)!;
  final emailController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // الموافقة على الشروط وسياسة الخصوصية (لازم تبقى هنا جوه الـ State)
  bool _acceptedLegal = false;
  bool _showLegalError = false;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {


    return Scaffold(
      appBar: AppBar(
        iconTheme: IconThemeData(color: AppColors.whiteColor),
        toolbarHeight: 150,

        backgroundColor: AppColors.blueColor,
        title: Container(
          child: Column(
            children: [
              Text(l10n.appName, style: TextStyle(
                color: AppColors.whiteColor,
                fontSize: AppSizes.xl5,
                fontWeight: FontWeight.bold,
              ),),
              Text(l10n.createaccount, style: AppStyles.semi20white),
              SizedBox(height: AppSizes.h(0.1)),

            ],
          ),
        ),

        centerTitle: true,
      ),

      body: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            children: [
              Container(
                height: AppSizes.h(2),
                decoration: BoxDecoration(
                  color: AppColors.blueColor,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(AppSizes.radiusXXL),
                    bottomRight: Radius.circular(AppSizes.radiusXXL),
                  ),
                ),
              ),

              Card(
                shadowColor: AppColors.blueColor,

                elevation: 5,
                color: AppColors.whiteColor,
                margin: EdgeInsets.all(AppSizes.spaceXL),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusXL),
                ),

                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSizes.w(5),
                        vertical: AppSizes.h(2),
                      ),
                      child: CustomTextField(
                        controller: nameController,
                        hintText: l10n.enteryourfullname,
                        labelText: l10n.fullName,
                        labelStyle: TextStyle(color: AppColors.blackColor),
                        prefixIcon: Icon(
                          Icons.person,
                          color: AppColors.greyColor,
                        ),
                        borderColor: AppColors.greyColor,
                      ),
                    ),

                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSizes.w(5),
                        vertical: AppSizes.h(2),
                      ),
                      child: CustomTextField(
                        controller: emailController,
                        hintText: l10n.pleaseenteryouremailaddress,
                        labelText: l10n.email,
                        keyboardType: TextInputType.emailAddress,
                        labelStyle: TextStyle(color: AppColors.blackColor),
                        prefixIcon: Icon(
                          Icons.email_outlined,
                          color: AppColors.greyColor,
                        ),
                        borderColor: AppColors.greyColor,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSizes.w(5),
                        vertical: AppSizes.h(2),
                      ),
                      child: CustomTextField(
                        controller: passwordController,
                        hintText: l10n.enteryourpassword,
                        labelText: l10n.password,
                        obscureText: _obscurePassword,
                        maxLines: 1,
                        labelStyle: TextStyle(color: AppColors.blackColor),
                        prefixIcon: Icon(Icons.lock_outline_rounded, color: AppColors.greyColor),
                        borderColor: AppColors.greyColor,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                            color: AppColors.greyColor,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSizes.w(5),
                        vertical: AppSizes.h(2),
                      ),
                      child: CustomTextField(

                        maxLines: 1,
                        controller: confirmPasswordController,
                        obscureText: _obscureConfirmPassword,
                        hintText: l10n.enteryourpassword,
                        labelText: l10n.confirmPassword,

                        labelStyle: TextStyle(color: AppColors.blackColor),
                        prefixIcon: Icon(
                          Icons.lock_outline_rounded,
                          color: AppColors.greyColor,
                        ),
                        borderColor: AppColors.greyColor,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirmPassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                            color: AppColors.greyColor,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureConfirmPassword = !_obscureConfirmPassword;
                            });
                          },
                        ),
                      ),
                    ),

                    // ━━━ الموافقة على الشروط وسياسة الخصوصية ━━━
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: AppSizes.w(4)),
                      child: LegalConsentCheckbox(
                        value: _acceptedLegal,
                        showError: _showLegalError,
                        onChanged: (v) => setState(() {
                          _acceptedLegal = v;
                          _showLegalError = false;
                        }),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // الزرار مقفول لحد ما المستخدم يوافق. الضغط عليه وهو مقفول
                    // بيظهر رسالة الخطأ (من غير ما نعدّل في BuildRegisterButton).
                    Padding(
                      padding: EdgeInsets.all(AppSizes.spaceLG),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _acceptedLegal
                            ? null
                            : () => setState(() => _showLegalError = true),
                        child: AbsorbPointer(
                          absorbing: !_acceptedLegal,
                          child: Opacity(
                            opacity: _acceptedLegal ? 1.0 : 0.55,
                            child: BuildRegisterButton(
                              nameController: nameController,
                              emailController: emailController,
                              passwordController: passwordController,
                              confirmPasswordController: confirmPasswordController,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}