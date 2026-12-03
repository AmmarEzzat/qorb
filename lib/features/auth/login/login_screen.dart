import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/app_sizes.dart';

import '../../../Screens/forget_password/forget_password_screen.dart';
import '../../../utils/Colors.dart';

import '../../../widget/custom_text_field.dart';
import '../Register/register_screen.dart';
import 'build_login.dart';


class LoginScreen extends StatefulWidget {
  static const String route = "LoginScreen";



  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'LoginScreen',
      screenClass: 'LoginScreen',
    );
  }

  AppLocalizations get l10n => AppLocalizations.of(context)!;
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;

  @override
  void dispose() {
    emailController.dispose();

    passwordController.dispose();
    super.dispose();
  }



  @override
  Widget build(BuildContext context) {

    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          toolbarHeight: 120,
          backgroundColor: AppColors.blueColor,
          title: Container(
            alignment: Alignment.center,

            child: Text(l10n.appName, style: TextStyle(
              color: AppColors.whiteColor,
              fontSize: AppSizes.xl5,
              fontWeight: FontWeight.bold,
            ),),
          ),

          centerTitle: true,
        ),
        body: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              children: [
                Container(
                  height: AppSizes.h(10),
                  decoration: BoxDecoration(
                    color: AppColors.blueColor,
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(AppSizes.radiusXXL),
                      bottomRight: Radius.circular(AppSizes.radiusXXL),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            l10n.welcomeback,

                            style: TextStyle(
                              color: AppColors.whiteColor,
                              fontSize: AppSizes.xl3,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusXL),
                  ),
                  shadowColor: AppColors.blueColor,
                  elevation: 5,
                  color: AppColors.whiteColor,
                  margin: EdgeInsets.symmetric(
                    vertical: AppSizes.h(3),
                    horizontal: AppSizes.w(3),
                  ),

                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSizes.w(5),
                          vertical: AppSizes.h(2),
                        ),
                        child: CustomTextField(

                          borderColor: AppColors.greyColor,
                          controller: emailController,
                          hintText: l10n.email,
                          keyboardType: TextInputType.emailAddress,

                          labelText: l10n.email,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.greyColor,
                          ),
                          hintStyle: TextStyle(color: AppColors.blackColor),
                          style: TextStyle(
                            fontSize: AppSizes.xl3,
                            fontWeight: FontWeight.bold,
                            color: AppColors.greyColor,
                          ),
                          prefixIcon: Icon(
                            Icons.email_outlined,
                            color: AppColors.greyColor,
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSizes.w(5),
                          vertical: AppSizes.h(2),
                        ),
                        child: CustomTextField(

                          controller: passwordController,
                          hintText: l10n.password,
                          maxLines: 1,
                          borderColor: AppColors.greyColor,
                          obscureText: _obscurePassword,
                          labelText: l10n.password,
                          labelStyle: TextStyle(
                            color: AppColors.greyColor,

                            fontSize: AppSizes.lg,
                            fontWeight: FontWeight.bold,
                          ),
                          prefixIcon: Icon(
                            Icons.lock_outline_rounded,
                            color: AppColors.greyColor,
                          ),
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
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,

                          children: [
                            InkWell(
                              onTap: () {
                                Navigator.pushNamed(context, ForgetPasswordScreen.route);
                              },

                              child: Text(
                                l10n.forgetPassword,
                                style: TextStyle(
                                  color: AppColors.blueColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: AppSizes.md,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSizes.w(5),
                          vertical: AppSizes.h(2),
                        ),
                        child: Container(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppSizes.w(5),
                              vertical: AppSizes.h(2),
                            ),
                            child: BuildLoginButton(emailController: emailController, passwordController: passwordController,),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSizes.w(5),
                          vertical: AppSizes.h(2),
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          l10n.dontHaveAccount,
                          style: TextStyle(color: AppColors.blackColor, fontSize: AppSizes.md),
                        ),
                        InkWell(
                          onTap: () {
                            Navigator.pushNamed(context, RegisterScreen.route);
                          },

                          child: Text(
                            l10n.createaccount,
                            style: TextStyle(
                              color: AppColors.blueColor,
                              fontWeight: FontWeight.bold,
                              fontSize: AppSizes.lg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        InkWell(
                          onTap: (){

                            Navigator.pushNamed(context, RegisterScreen.route);

                          },
                          child: Text(
                            "Register Now",
                            style: TextStyle(
                              color: AppColors.blueColor,
                              fontWeight: FontWeight.bold,
                              fontSize: AppSizes.lg,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
