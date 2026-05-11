
import 'package:flutter/material.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_home_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_home_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/search_patient_screen.dart';
import 'package:shafy/Screens/Register/register_screen.dart';
import 'package:shafy/Screens/Selected_Role/selected_role_screen.dart';
import 'package:shafy/Screens/complete_profile/complete_profile_screen.dart';
import 'package:shafy/Screens/forget_password/forget_password_screen.dart';
import 'package:shafy/Screens/login/login_screen.dart';
import 'package:shafy/splash_screen/splash_screen.dart';

import 'WritePrescription/WritePrescriptionScreen.dart';

void main(){

  runApp(MyApp());

}
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      routes: { LoginScreen.route: (context) => LoginScreen(),
        RegisterScreen.route: (context) => RegisterScreen(),
        SelectedRoleScreen.route:(context) => SelectedRoleScreen(),
        DoctorHomeScreen.route:(context) => DoctorHomeScreen(),
        PatientHomeScreen.route:(context) => PatientHomeScreen(),
        CompleteProfileScreen.route: (context) => CompleteProfileScreen(),
        SearchPatientScreen.route: (context) => SearchPatientScreen(),
        ForgetPasswordScreen.route: (context) => ForgetPasswordScreen(),
        SplashScreen.route: (context) => SplashScreen(),
        WritePrescriptionScreen.route: (context) => WritePrescriptionScreen(),
      },
      initialRoute: SplashScreen.route,
      debugShowCheckedModeBanner: false,
    );
  }
}
