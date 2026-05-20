
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_home_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_home_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/search_patient_screen.dart';
import 'package:shafy/Screens/Selected_Role/selected_role_screen.dart';
import 'package:shafy/Screens/complete_profile/complete_profile_screen.dart';
import 'package:shafy/Screens/forget_password/forget_password_screen.dart';
import 'package:shafy/splash_screen/splash_screen.dart';
import 'Screens/HomeScreens/Doctor_Home/doctor_profile/doctor_drawer.dart';
import 'Screens/HomeScreens/Doctor_Home/doctor_profile/doctor_profile_screen.dart';
import 'Screens/HomeScreens/Patient_Home/medical_record_details/medical_record_details_screen.dart';
import 'Screens/HomeScreens/Patient_Home/patient_profile/patient_drawer.dart';
import 'Screens/HomeScreens/Patient_Home/patient_profile/patient_profile_screen.dart';
import 'Screens/notification/notification_screen.dart';
import 'WritePrescription/WritePrescriptionScreen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'features/auth/Register/register_screen.dart';
import 'features/auth/login/login_screen.dart';
import 'features/view_model/auth_cubit.dart';
import 'features/view_model/prescription_state.dart';
import 'features/view_model/record_state.dart';
import 'features/view_model/search_cupit.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => AuthCubit()),
        BlocProvider(create: (context) => SearchCubit()),
        BlocProvider(create: (context) => PrescriptionCubit()),
        BlocProvider(create: (context) => RecordsCubit()),
      ],
      child: MyApp(),
    ),

  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      routes: {
        LoginScreen.route: (context) => LoginScreen(),
        RegisterScreen.route: (context) => RegisterScreen(),
        SelectedRoleScreen.route: (context) => SelectedRoleScreen(),
        DoctorHomeScreen.route: (context) => DoctorHomeScreen(),
        PatientHomeScreen.route: (context) => PatientHomeScreen(),
        CompleteProfileScreen.route: (context) => CompleteProfileScreen(),
        SearchPatientScreen.route: (context) => SearchPatientScreen(),
        ForgetPasswordScreen.route: (context) => ForgetPasswordScreen(),
        SplashScreen.route: (context) => SplashScreen(),
        WritePrescriptionScreen.route: (context) => WritePrescriptionScreen(),
        MedicalRecordDetailsScreen.route: (context) => MedicalRecordDetailsScreen(),
        NotificationsScreen.route: (context) => NotificationsScreen(),
        PatientProfileScreen.route: (context) => PatientProfileScreen(),
        DoctorProfileScreen.route: (context) => DoctorProfileScreen(),
      },

      // ← شيل initialRoute وحط home
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return SplashScreen();
          }
          if (snapshot.hasData) {
            return FutureBuilder(
              future: FirebaseFirestore.instance
                  .collection('users')
                  .doc(snapshot.data!.uid)
                  .get(),
              builder: (context, userSnapshot) {
                if (userSnapshot.connectionState == ConnectionState.waiting) {
                  return SplashScreen();
                }

                final data = userSnapshot.data?.data();

                // لو مفيش داتا خالص
                if (data == null) return LoginScreen();

                final role = data['role'] ?? '';

                if (role == 'doctor') return DoctorHomeScreen();
                if (role == 'patient') return PatientHomeScreen();

                // لو role فاضي → محتاج يكمل التسجيل
                return SelectedRoleScreen();
              },
            );
          }
          // مفيش يوزر → Login
          return LoginScreen();
        },
      ),
    );
  }
}