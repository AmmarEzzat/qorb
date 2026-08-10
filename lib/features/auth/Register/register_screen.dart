import 'package:flutter/material.dart';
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
  final nameController = TextEditingController();
  AppLocalizations get l10n => AppLocalizations.of(context)!;
  final emailController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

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
                        obscureText: true,
                        maxLines: 1,
                        labelStyle: TextStyle(color: AppColors.blackColor),
                        prefixIcon: Icon(Icons.lock_outline_rounded, color: AppColors.greyColor),
                        borderColor: AppColors.greyColor,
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
                        obscureText: true,
                        hintText: l10n.enteryourpassword,
                        labelText: l10n.confirmPassword,

                        labelStyle: TextStyle(color: AppColors.blackColor),
                        prefixIcon: Icon(
                          Icons.lock_outline_rounded,
                          color: AppColors.greyColor,
                        ),
                        borderColor: AppColors.greyColor,
                        suffixIcon: Icon(
                          Icons.remove_red_eye_rounded,
                          color: AppColors.greyColor,
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(AppSizes.spaceLG),
                      child:
                      BuildRegisterButton(
                        nameController: nameController,
                        emailController: emailController,
                        passwordController: passwordController,
                        confirmPasswordController: confirmPasswordController,
                      )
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
