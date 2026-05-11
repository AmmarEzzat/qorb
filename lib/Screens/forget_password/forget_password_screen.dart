import 'package:flutter/material.dart';
import '../../utils/Colors.dart';
import '../../utils/app_Styles.dart';
import '../../widget/custom_elevated_button.dart';
import '../../widget/custom_text_field.dart';

class ForgetPasswordScreen extends StatefulWidget {
  static const String route = "ForgetPasswordScreen";

  const ForgetPasswordScreen({super.key});

  @override
  State<ForgetPasswordScreen> createState() => _ForgetPasswordScreenState();
}

class _ForgetPasswordScreenState extends State<ForgetPasswordScreen> {
  final emailController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return SafeArea(
      child: Scaffold(
        resizeToAvoidBottomInset: true,

        appBar: AppBar(
          backgroundColor: AppColors.blueColor,
          iconTheme: IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Column(
            children: [
              Text("Forget Password", style: AppStyles.semi20white),
              Text("نسيت كلمة المرور", style: AppStyles.w800white),
            ],
          ),
        ),
        body: SingleChildScrollView(

          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: width * 0.05),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(height: height * 0.08),
          
                // Icon
                Icon(
                  Icons.lock_reset,
                  size: 80,
                  color: AppColors.blueColor,
                ),
          
                SizedBox(height: height * 0.03),
          
                Text(
                  "Enter your email and we'll send you a reset link",
                  textAlign: TextAlign.center,
                  style: AppStyles.w800grey,
                ),
          
                SizedBox(height: height * 0.04),
          
                CustomTextField(
                  controller: emailController,
                  hintText: "Enter your email",
                  labelText: "Email / البريد الالكتروني",
                  prefixIcon: Icon(Icons.email_outlined,
                      color: AppColors.greyColor),
                  labelStyle: TextStyle(color: AppColors.greyColor),
                ),
          
                SizedBox(height: height * 0.03),
          
                CustomElevatedButton(
                  text: "Send Reset Link / إرسال",
                  onbuttonClicked: () {
                    // بعدين Firebase
                    // FirebaseAuth.instance
                    //   .sendPasswordResetEmail(email: emailController.text);
                    Navigator.pop(context);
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