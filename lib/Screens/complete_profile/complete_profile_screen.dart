import 'package:flutter/material.dart';
import '../../utils/Colors.dart';
import '../../utils/app_Styles.dart';
import '../../widget/custom_elevated_button.dart';
import '../../widget/custom_text_field.dart';

class CompleteProfileScreen extends StatefulWidget {
  static const String route = "CompleteProfileScreen";


   CompleteProfileScreen({super.key, });

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final specializationController = TextEditingController();
  final licenseController = TextEditingController();
  final usernameController = TextEditingController();
  final ageController = TextEditingController();

  @override
  void dispose() {
    specializationController.dispose();
    licenseController.dispose();
    usernameController.dispose();
    ageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final role = ModalRoute.of(context)!.settings.arguments as String;
    bool isDoctor = role == "doctor";
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;


    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: isDoctor ? AppColors.blueColor : AppColors.greenColor,
          iconTheme: IconThemeData(color: Colors.white),
          title: Column(
            children: [
              Text("Complete Profile", style: AppStyles.semi20white),
              Text("أكمل بياناتك", style: AppStyles.w800white),
            ],
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: width * 0.05),
            child: Column(
              children: [
                SizedBox(height: height * 0.04),

                // Doctor Fields
                if (isDoctor) ...[
                  CustomTextField(
                    controller: specializationController,
                    hintText: "e.g. Cardiologist",
                    labelText: "Specialization / التخصص",
                    prefixIcon: Icon(Icons.medical_services_outlined,
                        color: AppColors.greyColor),
                    labelStyle: TextStyle(color: AppColors.greyColor),
                  ),
                  SizedBox(height: height * 0.02),
                  CustomTextField(
                    controller: licenseController,
                    hintText: "e.g. 12345",
                    labelText: "License Number / رقم النقابة",
                    prefixIcon: Icon(Icons.badge_outlined,
                        color: AppColors.greyColor),
                    labelStyle: TextStyle(color: AppColors.greyColor),
                  ),
                ],

                // Patient Fields
                if (!isDoctor) ...[
                  CustomTextField(
                    controller: usernameController,
                    hintText: "@username",
                    labelText: "Username / اسم المستخدم",
                    prefixIcon: Icon(Icons.alternate_email,
                        color: AppColors.greyColor),
                    labelStyle: TextStyle(color: AppColors.greyColor),
                  ),
                  SizedBox(height: height * 0.02),
                  CustomTextField(
                    controller: ageController,
                    hintText: "e.g. 25",
                    labelText: "Age / العمر",
                    prefixIcon: Icon(Icons.cake_outlined,
                        color: AppColors.greyColor),
                    labelStyle: TextStyle(color: AppColors.greyColor),
                  ),
                ],

                SizedBox(height: height * 0.04),

                CustomElevatedButton(
                  text: "Continue / متابعة",
                  backgroundColor: isDoctor
                      ? AppColors.blueColor
                      : AppColors.greenColor,
                  onbuttonClicked: () {
                    if (isDoctor) {
                      Navigator.pushNamed(context, "DoctorHomeScreen");
                    } else {
                      Navigator.pushNamed(context, "PatientHomeScreen");
                    }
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