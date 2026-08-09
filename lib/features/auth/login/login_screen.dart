import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/auth_state.dart';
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
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return BlocListener<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthLoading) {
            DialogUtils.showLoading(
              context: context,
              message: "جاري تسجيل الدخول...",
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
              title: "خطأ",
              posActionName: "حسناً",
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

            child: Icon(Icons.monitor_heart, size: 80, color: Colors.white),
          ),

          centerTitle: true,
        ),
        body: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              children: [
                Container(
                  height: height * 0.10,
                  decoration: BoxDecoration(
                    color: AppColors.blueColor,
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(25),
                      bottomRight: Radius.circular(25),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Welcome Back",
                            style: TextStyle(
                              color: AppColors.whiteColor,
                              fontSize: 25,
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
                    borderRadius: BorderRadiusGeometry.circular(20),
                  ),
                  shadowColor: AppColors.blueColor,
                  elevation: 5,
                  color: AppColors.whiteColor,
                  margin: EdgeInsetsGeometry.symmetric(
                    vertical: height * 0.03,
                    horizontal: width * 0.03,
                  ),

                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: width * 0.05,
                          vertical: height * 0.02,
                        ),
                        child: CustomTextField(

                          borderColor: AppColors.greyColor,
                          controller: emailController,
                          hintText: "Enter your email ",
                          labelText: "email/البريد الالكتروني",
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.greyColor,
                          ),
                          hintStyle: TextStyle(color: AppColors.blackColor),
                          style: TextStyle(
                            fontSize: 25,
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
                          horizontal: width * 0.05,
                          vertical: height * 0.02,
                        ),
                        child: CustomTextField(

                          controller: passwordController,
                          hintText: "Enter your password",
                          maxLines: 1,
                          borderColor: AppColors.greyColor,
                          obscureText: true,
                          labelText: "Password / كلمة المرور",
                          labelStyle: TextStyle(
                            color: AppColors.greyColor,

                            fontSize: 15,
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
                          horizontal: width * 0.05,
                          vertical: height * 0.02,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,

                          children: [
                            InkWell(
                              onTap: () {
                                Navigator.pushNamed(context, ForgetPasswordScreen.route);
                              },

                              child: Text(
                                "Forget password?",
                                style: TextStyle(
                                  color: AppColors.blueColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: width * 0.05,
                          vertical: height * 0.02,
                        ),
                        child: Container(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: width * 0.05,
                              vertical: height * 0.02,
                            ),
                            child: BuildLoginButton(emailController: emailController, passwordController: passwordController,),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: width * 0.05,
                          vertical: height * 0.02,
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
                          "Don’t Have Account ? ",
                          style: TextStyle(color: AppColors.blackColor),
                        ),
                        InkWell(
                          onTap: () {
                            Navigator.pushNamed(context, RegisterScreen.route);
                          },

                          child: Text(
                            "Create Account",
                            style: TextStyle(
                              color: AppColors.blueColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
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
                            "سجل الان",
                            style: TextStyle(
                              color: AppColors.blueColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        Text(
                          " ? ليس لديك حساب ",
                          style: TextStyle(
                            color: AppColors.greyColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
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
