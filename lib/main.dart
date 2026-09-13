import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_appointment_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_details_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_home_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_list_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/patient_record_list_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/visit_notes_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_home_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/search_patient_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_profile/patient_appointment_screen.dart';
import 'package:shafy/Screens/Selected_Role/selected_role_screen.dart';
import 'package:shafy/Screens/SharedPrescriptions/SharedPrescriptionsScreen.dart';
import 'package:shafy/Screens/appointments/doctor_schedule_screen.dart';
import 'package:shafy/Screens/assistant/add_assistant_screen.dart';
import 'package:shafy/Screens/assistant/assistant_home_screen.dart';
import 'package:shafy/Screens/assistant/assistant_management_screen.dart';
import 'package:shafy/Screens/assistant/link_assistant_screen.dart';
import 'package:shafy/Screens/assistant/terminated_screen.dart';
import 'package:shafy/Screens/assistant/today_queue_screen.dart';
import 'package:shafy/Screens/book_appointment_screen.dart';
import 'package:shafy/Screens/complete_profile/complete_profile_screen.dart';
import 'package:shafy/Screens/family/manage_family_screen.dart';
import 'package:shafy/Screens/forget_password/forget_password_screen.dart';
import 'package:shafy/Screens/medical_profile/doctor_view_patient_profile.dart';
import 'package:shafy/Screens/medical_profile/medical_profile_setup_screen.dart';
import 'package:shafy/Screens/medicine_reminders/medicine_reminder_screen.dart';
import 'package:shafy/Screens/notification/notification_services.dart';
import 'package:shafy/Screens/organization/add_branch_screen.dart';
import 'package:shafy/Screens/organization/add_clinic_screen.dart';
import 'package:shafy/Screens/organization/browse_branches_screen.dart';
import 'package:shafy/Screens/organization/browse_clinic_doctors_screen.dart';
import 'package:shafy/Screens/organization/browse_clinics_screen.dart';
import 'package:shafy/Screens/organization/browse_organizations_screen.dart';
import 'package:shafy/Screens/organization/clinics_management_screen.dart';
import 'package:shafy/Screens/organization/doctor_organization_invitations_screen.dart';
import 'package:shafy/Screens/organization/invite_doctor_screen.dart';
import 'package:shafy/Screens/organization/organization_appointments_screen.dart';
import 'package:shafy/Screens/organization/organization_docrors_screen.dart';
import 'package:shafy/Screens/organization/organization_home_screen.dart';
import 'package:shafy/Screens/organization/organization_sent_invitations_screen.dart';
import 'package:shafy/Screens/organization/register_organization_screen.dart';
import 'package:shafy/Screens/vital_signs/vital_signs_screen.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/assistant/view_model/assistant_cupit.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/rating/rating_cupit.dart';
import 'package:shafy/features/reminders/reminder_cupit.dart';
import 'package:shafy/features/view_model/family_cupit.dart';
import 'package:shafy/features/view_model/medical_profile_state.dart';
import 'package:shafy/features/view_model/prescription_state.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/splash_screen/splash_screen.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/app_theme.dart';
import 'package:shafy/utils/locale_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'Screens/HomeScreens/Doctor_Home/doctor_profile/doctor_profile_screen.dart';
import 'Screens/HomeScreens/Patient_Home/medical_record_details/medical_record_details_screen.dart';
import 'Screens/HomeScreens/Patient_Home/patient_profile/patient_profile_screen.dart';
import 'Screens/notification/notification_screen.dart';
import 'Screens/onboarding/onboarding_screen.dart';
import 'Screens/prescriptions/prescriptionsscreen.dart';
import 'WritePrescription/WritePrescriptionScreen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'features/auth/Register/register_screen.dart';
import 'features/auth/login/login_screen.dart';
import 'features/view_model/auth_cubit.dart';
import 'features/view_model/record_state.dart';
import 'features/view_model/search_cupit.dart';
import 'firebase_options.dart';
import 'package:flutter_localizations/flutter_localizations.dart';


final Completer<void> _firebaseReady = Completer<void>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } on FirebaseException catch (e) {
      if (e.code != 'duplicate-app') {
        rethrow;
      }

      debugPrint('Firebase already initialized');
    }

    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
    );

    await NotificationService.initBasicOnly();

    if (!_firebaseReady.isCompleted) {
      _firebaseReady.complete();
    }

    runApp(
      ChangeNotifierProvider(
        create: (_) => LocaleProvider(),
        child: const MyApp(),
      ),
    );

    _setupBackgroundTasks();
  } catch (e, stackTrace) {
    if (!_firebaseReady.isCompleted) {
      _firebaseReady.completeError(e);
    }

    debugPrint('Startup error: $e');
    debugPrintStack(stackTrace: stackTrace);

    runApp(
      ChangeNotifierProvider(
        create: (_) => LocaleProvider(),
        child: const MyApp(),
      ),
    );
  }
}

void _setupBackgroundTasks() async {
  try {

    await NotificationService.requestPermissions();


    await FirebaseMessaging.instance.requestPermission();

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (message.notification != null) {
        NotificationService.showInstantNotification(
          title: message.notification!.title ?? 'Shafy',
          body: message.notification!.body ?? '',
        );
      }
    });

    // تحديث التوكن في Firestore عند تسجيل الدخول أو تغيير الحالة
    FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user != null) {
        final token = await FirebaseMessaging.instance.getToken();

        if (token != null) {
          final userRef = FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid);

          final userDoc = await userRef.get();

          if (userDoc.exists) {
            await userRef.set(
              {'fcmToken': token},
              SetOptions(merge: true),
            );

            debugPrint(
              'FCM TOKEN SAVED => users/${user.uid}',
            );
          } else {
            debugPrint(
              'FCM SKIPPED => users/${user.uid} does not exist',
            );
          }
        }
      }
    });

    // طباعة التوكن للديناج (اختياري)

    final currentToken = await FirebaseMessaging.instance.getToken();
    debugPrint('FCM Token: $currentToken');

  } catch (e) {
    debugPrint('Notification setup error: $e');
  }
}

class MyApp extends StatefulWidget {

  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _splashDone = false;
  bool _onboardingDone = false;
  bool _checkingOnboarding = true;
  @override
  void initState() {
    super.initState();
    _checkOnboarding();
    _waitForSplash();
  }

  Future<void> _waitForSplash() async {
    await Future.wait([
      Future.delayed(const Duration(seconds: 6)),
      _firebaseReady.future.catchError((_) {}),
    ]);
    if (mounted) setState(() => _splashDone = true);
  }
  Future<void> _checkOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    final done = prefs.getBool('onboarding_done') ?? false;
    setState(() {
      _onboardingDone = done;
      _checkingOnboarding = false;
    });
  }
  @override
  Widget build(BuildContext context) {
    final localeProvider = context.watch<LocaleProvider>();

    if (!_splashDone || _checkingOnboarding) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        locale: localeProvider.locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => _buildResponsiveWrapper(context, child!),
        home: const SplashScreen(),
      );
    }

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.theme,
            locale: localeProvider.locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => _buildResponsiveWrapper(context, child!),
            home: const Scaffold(
                body: Center(child: CircularProgressIndicator())),
          );
        }

        final user = snapshot.data;

        return KeyedSubtree(
          key: ValueKey(user?.uid ?? 'logged_out'),
          child: MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => AuthCubit()),
              BlocProvider(create: (_) => SearchCubit()),
              BlocProvider(create: (_) => RecordsCubit()),
              BlocProvider(create: (_) => PrescriptionCubit()),
              BlocProvider(create: (_) => MedicalProfileCubit()),
              BlocProvider(create: (_) => FamilyCubit()),
              BlocProvider(create: (_) => ReminderCubit()),
              BlocProvider(create: (_) => AppointmentCubit()),
              BlocProvider(create: (_) => AssistantCubit()),
              BlocProvider(create: (_) => RatingCubit()),
              BlocProvider(create: (_) => OrganizationCubit()),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.theme,
              locale: localeProvider.locale,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => _buildResponsiveWrapper(context, child!),
              routes: {
                LoginScreen.route: (_) => LoginScreen(),
                RegisterScreen.route: (_) => RegisterScreen(),
                SelectedRoleScreen.route: (_) => SelectedRoleScreen(),
                DoctorHomeScreen.route: (_) => DoctorHomeScreen(),
                PatientHomeScreen.route: (_) => PatientHomeScreen(),
                AssistantHomeScreen.route: (_) => AssistantHomeScreen(),
                TerminatedScreen.route: (_) => TerminatedScreen(),
                CompleteProfileScreen.route: (_) => CompleteProfileScreen(),
                SearchPatientScreen.route: (_) => SearchPatientScreen(),
                ForgetPasswordScreen.route: (_) => ForgetPasswordScreen(),
                SplashScreen.route: (_) => SplashScreen(),
                NotificationsScreen.route: (_) => NotificationsScreen(),
                PatientProfileScreen.route: (_) => PatientProfileScreen(),
                DoctorProfileScreen.route: (_) => DoctorProfileScreen(),
                DoctorScheduleScreen.route: (_) => DoctorScheduleScreen(),
                MedicalProfileSetupScreen.route: (_) => MedicalProfileSetupScreen(),
                DoctorViewPatientProfileScreen.route: (_) => DoctorViewPatientProfileScreen(),
                ManageFamilyScreen.route: (_) => ManageFamilyScreen(),
                MedicineReminderScreen.route: (_) => MedicineReminderScreen(),
                DoctorAppointmentsScreen.route: (_) => DoctorAppointmentsScreen(),
                PatientAppointmentsScreen.route: (_) => PatientAppointmentsScreen(),
                DoctorsListScreen.route: (_) => DoctorsListScreen(),
                DoctorDetailsScreen.route: (_) => DoctorDetailsScreen(),
                LinkAssistantScreen.route: (_) => LinkAssistantScreen(),
                AssistantsManagementScreen.route: (_) => AssistantsManagementScreen(),
                AddAssistantScreen.route: (_) => AddAssistantScreen(),
                TodayQueueScreen.route: (_) => TodayQueueScreen(),
                OnboardingScreen.route: (_) => OnboardingScreen(),
                PrescriptionsScreen.route: (_) => PrescriptionsScreen(),
                VitalSignsScreen.route: (_) => VitalSignsScreen(),
                VisitNotesScreen.route: (_) => VisitNotesScreen(),
                SharedPrescriptionsScreen.route: (_) =>SharedPrescriptionsScreen(),
                PatientRecordsListScreen.route: (_) =>PatientRecordsListScreen(),
                RegisterOrganizationScreen.route: (_) => RegisterOrganizationScreen(),
                OrganizationHomeScreen.route: (_) => OrganizationHomeScreen(),
                DoctorOrganizationInvitationsScreen.route: (_) => DoctorOrganizationInvitationsScreen(),
                AddBranchScreen.route: (_) => AddBranchScreen(),
                ClinicsManagementScreen.route: (_) => ClinicsManagementScreen(),
                AddClinicScreen.route: (_) => AddClinicScreen(),
                InviteDoctorScreen.route: (_) => InviteDoctorScreen(),
                OrganizationDoctorsScreen.route: (_) => OrganizationDoctorsScreen(),
                OrganizationSentInvitationsScreen.route: (_) => OrganizationSentInvitationsScreen(),
                OrganizationAppointmentsScreen.route: (_) => const OrganizationAppointmentsScreen(),
                BrowseOrganizationsScreen.route: (_) => BrowseOrganizationsScreen(),
                BrowseBranchesScreen.route: (_) => BrowseBranchesScreen(),
                BrowseClinicsScreen.route: (_) => BrowseClinicsScreen(),
                BrowseClinicDoctorsScreen.route: (_) => BrowseClinicDoctorsScreen(),
              },
              onGenerateRoute: (settings) {
                if (settings.name == WritePrescriptionScreen.route) {
                  return MaterialPageRoute(
                    builder: (_) => WritePrescriptionScreen(),
                    settings: settings,
                  );
                }
                if (settings.name == BookAppointmentScreen.route) {
                  return MaterialPageRoute(
                    builder: (_) => BookAppointmentScreen(),
                    settings: settings,
                  );
                }
                if (settings.name == MedicalRecordDetailsScreen.route) {
                  return MaterialPageRoute(
                    builder: (_) => MedicalRecordDetailsScreen(),
                    settings: settings,
                  );
                }
                if (settings.name == TodayQueueScreen.route) {
                  return MaterialPageRoute(
                    builder: (_) => TodayQueueScreen(),
                    settings: settings,
                  );
                }
                if (settings.name == DoctorAppointmentsScreen.route) {
                  return MaterialPageRoute(
                    builder: (_) => DoctorAppointmentsScreen(),
                    settings: settings,
                  );
                }
                return null;
              },
              home: user == null
                  ? _onboardingDone
                  ? LoginScreen()
                  : OnboardingScreen() // ← لو أول مرة
                  : _HomeDecider(uid: user.uid),
            ),
          ),
        );
      },
    );
  }

  Widget _buildResponsiveWrapper(BuildContext context, Widget child) {
    AppSizes.init(context);

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaleFactor:
            MediaQuery.of(context).textScaleFactor.clamp(0.8, 1.2),
      ),
      child: child,
    );
  }
}

class _HomeDecider extends StatefulWidget {
  final String uid;

  const _HomeDecider({
    required this.uid,
  });

  @override
  State<_HomeDecider> createState() => _HomeDeciderState();
}

class _HomeDeciderState extends State<_HomeDecider> {
  late Future<DocumentSnapshot<Map<String, dynamic>>> _userFuture;

  @override
  void initState() {
    super.initState();

    debugPrint('========== HOME DECIDER ==========');
    debugPrint('HOME UID => ${widget.uid}');
    debugPrint(
      'FIREBASE PROJECT => ${Firebase.app().options.projectId}',
    );
    debugPrint(
      'FIREBASE APP ID => ${Firebase.app().options.appId}',
    );

    _userFuture = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.uid)
        .get();
  }

  @override
  Widget build(BuildContext context) {
    debugPrint(
      'HOME DECIDER BUILD => uid: ${widget.uid}',
    );

    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: _userFuture,
      builder: (context, snapshot) {
        debugPrint(
          'HOME DECIDER STATE => '
              'connection: ${snapshot.connectionState}, '
              'hasData: ${snapshot.hasData}, '
              'hasError: ${snapshot.hasError}',
        );

        if (snapshot.hasError) {
          debugPrint(
            'HOME DECIDER ERROR => ${snapshot.error}',
          );

          return Scaffold(
            body: Center(
              child: Text(
                'حدث خطأ في تحميل بيانات المستخدم\n'
                    '${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          debugPrint(
            'HOME DECIDER => USER DOCUMENT NOT FOUND',
          );

          return const Scaffold(
            body: Center(
              child: Text(
                'بيانات المستخدم غير موجودة',
              ),
            ),
          );
        }

        final data = snapshot.data!.data();
        debugPrint('========== FIRESTORE USER DEBUG ==========');
        debugPrint('UID => ${widget.uid}');
        debugPrint('EXISTS => ${snapshot.data!.exists}');
        debugPrint('DATA => $data');
        debugPrint('ROLE => ${data?['role']}');
        debugPrint('EMAIL => ${data?['email']}');
        debugPrint('NAME => ${data?['name']}');
        debugPrint('PROFILE => ${data?['profileCompleted']}');
        debugPrint('==========================================');

        debugPrint(
          'HOME DECIDER DATA => $data',
        );

        final role = (data?['role'] ?? '')
            .toString()
            .trim()
            .toLowerCase();

        final profileCompleted =
            data?['profileCompleted'] == true;

        final organizationId =
        data?['organizationId'];

        debugPrint(
          'HOME DECIDER ROLE => "$role"',
        );

        debugPrint(
          'HOME DECIDER PROFILE => $profileCompleted',
        );

        debugPrint(
          'HOME DECIDER ORGANIZATION => $organizationId',
        );

        // المستخدم لسه محددش Role
        if (role.isEmpty) {
          debugPrint(
            'HOME DECIDER => SelectedRoleScreen',
          );

          return  SelectedRoleScreen();
        }

        // Doctor / Patient profile incomplete
        if (!profileCompleted &&
            (role == 'doctor' || role == 'patient')) {
          debugPrint(
            'HOME DECIDER => CompleteProfileScreen',
          );

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;

            Navigator.pushNamedAndRemoveUntil(
              context,
              CompleteProfileScreen.route,
                  (route) => false,
              arguments: role,
            );
          });

          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // Organization Admin بدون مؤسسة
        if (role == 'organization_admin' &&
            organizationId == null) {
          debugPrint(
            'HOME DECIDER => RegisterOrganizationScreen',
          );

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;

            Navigator.pushNamedAndRemoveUntil(
              context,
              RegisterOrganizationScreen.route,
                  (route) => false,
            );
          });

          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        switch (role) {
          case 'doctor':
            debugPrint(
              'HOME DECIDER => DoctorHomeScreen',
            );

            return const DoctorHomeScreen();

          case 'patient':
            debugPrint(
              'HOME DECIDER => PatientHomeScreen',
            );

            return const PatientHomeScreen();

          case 'assistant':
            debugPrint(
              'HOME DECIDER => AssistantHomeScreen',
            );

            return const AssistantHomeScreen();

          case 'terminated':
            debugPrint(
              'HOME DECIDER => TerminatedScreen',
            );

            return const TerminatedScreen();

          case 'organization_admin':
            debugPrint(
              'HOME DECIDER => OrganizationHomeScreen',
            );

            return const OrganizationHomeScreen();

          default:
            debugPrint(
              'HOME DECIDER => UNKNOWN ROLE: "$role"',
            );

            return  SelectedRoleScreen();
        }
      },
    );
  }
}
