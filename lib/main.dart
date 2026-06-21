import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_appointment_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_details_screen.dart';

import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_home_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_list_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_home_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/search_patient_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_profile/patient_appointment_screen.dart';
import 'package:shafy/Screens/Selected_Role/selected_role_screen.dart';
import 'package:shafy/Screens/appointments/doctor_schedule_screen.dart';
import 'package:shafy/Screens/book_appointment_screen.dart';
import 'package:shafy/Screens/complete_profile/complete_profile_screen.dart';
import 'package:shafy/Screens/family/manage_family_screen.dart';
import 'package:shafy/Screens/forget_password/forget_password_screen.dart';
import 'package:shafy/Screens/medical_profile/doctor_view_patient_profile.dart';
import 'package:shafy/Screens/medical_profile/medical_profile_setup_screen.dart';
import 'package:shafy/Screens/medicine_reminders/medicine_reminder_screen.dart';
import 'package:shafy/Screens/notification/notification_services.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/rating/rating_cupit.dart';
import 'package:shafy/features/reminders/reminder_cupit.dart';
import 'package:shafy/features/view_model/family_cupit.dart';
import 'package:shafy/features/view_model/medical_profile_state.dart';

import 'package:shafy/splash_screen/splash_screen.dart';





import 'Screens/HomeScreens/Doctor_Home/doctor_profile/doctor_profile_screen.dart';
import 'Screens/HomeScreens/Patient_Home/medical_record_details/medical_record_details_screen.dart';

import 'Screens/HomeScreens/Patient_Home/patient_profile/patient_profile_screen.dart';
import 'Screens/notification/notification_screen.dart';
import 'WritePrescription/WritePrescriptionScreen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'features/auth/Register/register_screen.dart';
import 'features/auth/login/login_screen.dart';
import 'features/view_model/auth_cubit.dart';
import 'features/view_model/record_state.dart';
import 'features/view_model/search_cupit.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();


  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);



  await NotificationService.init();
  await FirebaseMessaging.instance.requestPermission();
  final token = await FirebaseMessaging.instance.getToken();
  print('FCM Token: $token');

// حفظ الـ token في Firestore
  if (token != null) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'fcmToken': token});
    }
  }
  FirebaseMessaging.onMessage.listen((message) {
    NotificationService.showInstantNotification(
      title: message.notification?.title ?? '',
      body: message.notification?.body ?? '',
    );
  });

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => AuthCubit()),
        BlocProvider(create: (context) => SearchCubit()),
        BlocProvider(create: (context) => MedicalProfileCubit()),
        BlocProvider(create: (context) => RecordsCubit()),
        BlocProvider(create: (context) => FamilyCubit()),
        BlocProvider(create: (context) => ReminderCubit()),
        BlocProvider(create: (context) => AppointmentCubit()),
        BlocProvider(create: (context) => RatingCubit()),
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
        DoctorDetailsScreen.route: (context) => DoctorDetailsScreen(),

        DoctorsListScreen.route: (context) => DoctorsListScreen(),
        ManageFamilyScreen.route: (context) => ManageFamilyScreen(),
        RegisterScreen.route: (context) => RegisterScreen(),
        MedicalProfileSetupScreen.route: (context) => MedicalProfileSetupScreen(),
        DoctorViewPatientProfileScreen.route: (context) => DoctorViewPatientProfileScreen(),
        SelectedRoleScreen.route: (context) => SelectedRoleScreen(),
        DoctorHomeScreen.route: (context) => DoctorHomeScreen(),
        MedicineReminderScreen.route: (context) => MedicineReminderScreen(),
        PatientHomeScreen.route: (context) => PatientHomeScreen(),
        CompleteProfileScreen.route: (context) => CompleteProfileScreen(),
        SearchPatientScreen.route: (context) => SearchPatientScreen(),
        ForgetPasswordScreen.route: (context) => ForgetPasswordScreen(),
        SplashScreen.route: (context) => SplashScreen(),
        WritePrescriptionScreen.route: (context) => WritePrescriptionScreen(),
        DoctorScheduleScreen.route: (context) => DoctorScheduleScreen(),
        BookAppointmentScreen.route: (context) => BookAppointmentScreen(),
        DoctorAppointmentsScreen.route: (context) => DoctorAppointmentsScreen(),
        PatientAppointmentsScreen.route: (context) => PatientAppointmentsScreen(),
        NotificationsScreen.route: (context) => NotificationsScreen(),
        PatientProfileScreen.route: (context) => PatientProfileScreen(),
        DoctorProfileScreen.route: (context) => DoctorProfileScreen(),
        DoctorScheduleScreen.route: (context) => DoctorScheduleScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == MedicalRecordDetailsScreen.route) {
          return MaterialPageRoute(
            builder: (context) => MedicalRecordDetailsScreen(),
            settings: settings,
          );
        }
        if (settings.name == WritePrescriptionScreen.route) {
          return MaterialPageRoute(
            builder: (context) => WritePrescriptionScreen(),
            settings: settings,
          );
        }
        return null;
      },

      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SplashScreen();
          }
          if (snapshot.hasData) {
            return FutureBuilder(
              future: FirebaseFirestore.instance
                  .collection('users')
                  .doc(snapshot.data!.uid)
                  .get(),
              builder: (context, userSnapshot) {
                if (userSnapshot.connectionState == ConnectionState.waiting) {
                  return const SplashScreen();
                }
                final role = userSnapshot.data?.data()?['role'] ?? '';
                if (role == 'doctor') return const DoctorHomeScreen();
                if (role == 'patient') return const PatientHomeScreen();
                return SelectedRoleScreen();
              },
            );
          }
          return LoginScreen();
        },
      ),
    );
  }
}
