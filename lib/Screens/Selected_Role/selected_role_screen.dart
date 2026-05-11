import 'package:flutter/material.dart';

import '../../utils/Colors.dart';
import '../../utils/app_Styles.dart';
import '../../widget/custom_card.dart';
import '../Complete_Profile/complete_profile_screen.dart';

class SelectedRoleScreen extends StatefulWidget {
  static String route = "SelectedRoleScreen";

  SelectedRoleScreen({super.key});

  @override
  State<SelectedRoleScreen> createState() => _SelectedRoleScreenState();
}

class _SelectedRoleScreenState extends State<SelectedRoleScreen> {
  int selectedIndex = -1;

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Padding(
        padding: EdgeInsetsGeometry.symmetric(horizontal: width * 0.06),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(height: height * 0.2),
            Text("Select Your Role",
                style: AppStyles.semi16black.copyWith(fontSize: 25)),
            SizedBox(height: height * 0.02),
            Text("اختر دورك",
                style: AppStyles.w800grey.copyWith(fontSize: 28)),
            SizedBox(height: height * 0.02),
            Text(
              "Choose How You Want To use The App ",
              style: AppStyles.w800grey.copyWith(fontSize: 15),
            ),
            SizedBox(height: height * 0.05),

            // Doctor Card
            RoleCard(
              title: "Doctor",
              titleAr: "طبيب",
              subtitle: "Manage patients and prescriptions",
              icon: Icons.medical_services_outlined,
              iconColor: AppColors.blueColor,
              isSelected: selectedIndex == 0,
              onTap: () {
                setState(() => selectedIndex = 0);
                Future.delayed(Duration(milliseconds: 300), () {
                  Navigator.pushNamed(
                    context,
                    CompleteProfileScreen.route,
                    arguments: "doctor", // ← بعت doctor
                  );
                });
              },
            ),

            SizedBox(height: height * 0.02),

            // Patient Card
            RoleCard(
              title: "Patient",
              titleAr: "مريض",
              subtitle: "View records and reminders",
              icon: Icons.person_outline,
              iconColor: AppColors.greenColor,
              isSelected: selectedIndex == 1,
              onTap: () {
                setState(() => selectedIndex = 1);
                Future.delayed(Duration(milliseconds: 300), () {
                  Navigator.pushNamed(
                    context,
                    CompleteProfileScreen.route,
                    arguments: "patient", // ← بعت patient
                  );
                });
              },
            ),

            SizedBox(height: height * 0.04),
          ],
        ),
      ),
    );
  }
}