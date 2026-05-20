import 'package:flutter/material.dart';

import '../../../Screens/Selected_Role/selected_role_screen.dart';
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

    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        iconTheme: IconThemeData(color: AppColors.whiteColor),
        toolbarHeight: 150,

        backgroundColor: AppColors.blueColor,
        title: Container(
          child: Column(
            children: [
              Icon(Icons.monitor_heart, size: 100, color: Colors.white),
              Text("Create Account", style: AppStyles.semi20white),
              SizedBox(height: height * 0.001),
              Text("انشاء حساب جديد", style: AppStyles.w800white),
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
                height: height * 0.02,
                decoration: BoxDecoration(
                  color: AppColors.blueColor,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(30),
                    bottomRight: Radius.circular(30),
                  ),
                ),
              ),

              Card(
                shadowColor: AppColors.blueColor,

                elevation: 5,
                color: AppColors.whiteColor,
                margin: EdgeInsetsGeometry.all(20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadiusGeometry.circular(20),
                ),

                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: width * 0.05,
                        vertical: height * 0.02,
                      ),
                      child: CustomTextField(
                        controller: nameController,
                        hintText: "Enter your full name ",
                        labelText: "full name / الاسم كامل",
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
                        horizontal: width * 0.05,
                        vertical: height * 0.02,
                      ),
                      child: CustomTextField(
                        controller: emailController,
                        hintText: "Enter your email ",
                        labelText: "Email / البريد الالكتروني",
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
                        horizontal: width * 0.05,
                        vertical: height * 0.02,
                      ),
                      child: CustomTextField(
                        controller: passwordController,
                        hintText: "Enter your password  ",
                        labelText: "Password / كلمة المرور",
                        obscureText: true,
                        maxLines: 1,
                        labelStyle: TextStyle(color: AppColors.blackColor),
                        prefixIcon: Icon(Icons.lock_outline_rounded, color: AppColors.greyColor),
                        borderColor: AppColors.greyColor,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: width * 0.05,
                        vertical: height * 0.02,
                      ),
                      child: CustomTextField(

                        maxLines: 1,
                        controller: confirmPasswordController,
                        obscureText: true,
                        hintText: "Enter your password ",
                        labelText: "Password / تاكيد كلمة المرور ",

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
                      padding: const EdgeInsets.all(15),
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
