import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/auth_state.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/app_text_styles.dart';
import 'package:shafy/utils/dialog_utils.dart';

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
  AppLocalizations get l10n => AppLocalizations.of(context)!;
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    emailController.dispose();

    passwordController.dispose();
    super.dispose();
  }



  @override
  Widget build(BuildContext context) {

    final l10n = AppLocalizations.of(context)!;
    return BlocListener<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthLoading) {
            DialogUtils.showLoading(
              context: context,
              message: l10n.loggingin,
            );
          } else {
            // ← أغلق الـ Loading عند أي state تاني
            DialogUtils.hideLoading(context);
          }

          if (state is AuthSuccess) {
            // StreamBuilder في main.dart هيتكلم عن الـ Navigation
          }

          if (state is AuthError) {
            DialogUtils.showMessage(
              context: context,
              message: state.message,
              title: l10n.error,
              posActionName: l10n.ok,
            );
          }
        },

     child:  SafeArea(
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
                          obscureText: true,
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
                          suffixIcon: Icon(
                            Icons.remove_red_eye_rounded,
                            color: AppColors.greyColor,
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
    ));
  }
}
