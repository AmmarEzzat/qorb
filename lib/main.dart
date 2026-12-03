import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'package:shafy/features/diabetic_chart/view_model/diabetic_chart_cubit.dart';
import 'package:shafy/Screens/diabetic_chart/diabetic_chart_screen.dart';
import 'package:shafy/Screens/diabetic_chart/diabetic_charts_screen.dart';
import 'package:shafy/Screens/diabetic_chart/diabetic_report_details_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_appointment_screen.dart';
import 'package:shafy/Screens/assistant/today_queue_screen.dart';
import 'package:shafy/Screens/book_appointment_screen.dart';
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
import 'package:shafy/core/server/server_configuration.dart';
import 'package:shafy/core/server/firebase_startup.dart';
import 'package:shafy/app/app_routes.dart';
import 'package:shafy/app/home_decider.dart';
import 'Screens/HomeScreens/Patient_Home/medical_record_details/medical_record_details_screen.dart';
import 'Screens/onboarding/onboarding_screen.dart';
import 'WritePrescription/WritePrescriptionScreen.dart';
import 'core/notifications/notification_service.dart';
import 'features/auth/login/login_screen.dart';
import 'features/view_model/auth_cubit.dart';
import 'features/view_model/record_state.dart';
import 'features/view_model/search_cupit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shafy/core/services/deep_link_service.dart';
import 'package:shafy/core/updates/app_update.dart';

final Completer<void> _firebaseReady = Completer<void>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    // اخفاء زراير وسريط النظام السفلي (System Navigation Bar) على الموبايل فقط
    if (!kIsWeb) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }

    await FirebaseStartup.initialize();

    await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);

    unawaited(
      FirebaseAnalytics.instance
          .logEvent(
            name: 'qorb_test',
            parameters: {'test': 'analytics_working'},
          )
          .catchError((e) => debugPrint('Analytics Error: $e')),
    );

    if (!_firebaseReady.isCompleted) {
      _firebaseReady.complete();
    }
  } catch (e, stackTrace) {
    if (!_firebaseReady.isCompleted) {
      _firebaseReady.completeError(e);
    }
    debugPrint('Startup error: $e');
    debugPrintStack(stackTrace: stackTrace);
  }

  runApp(
    ChangeNotifierProvider(
      create: (_) => LocaleProvider(),
      child: const MyApp(),
    ),
  );

  _setupBackgroundTasks();
}

void _setupBackgroundTasks() async {
  if (kIsWeb)
    return; // تعطيل كامل لخدمات الإشعارات الخلفية على الويب لمنع أي خطأ أو استثناء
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

    // ØªØ­Ø¯ÙŠØ« Ø§Ù„ØªÙˆÙƒÙ† ÙÙŠ Firestore Ø¹Ù†Ø¯ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„ Ø£Ùˆ ØªØºÙŠÙŠØ± Ø§Ù„Ø­Ø§Ù„Ø©
    FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user != null) {
        final token = await FirebaseMessaging.instance.getToken();

        if (token != null) {
          final userRef = FirebaseFirestore.instance
              .collection(ServerConfiguration.usersCollection)
              .doc(user.uid);

          final userDoc = await userRef.get();

          if (userDoc.exists) {
            await userRef.set({'fcmToken': token}, SetOptions(merge: true));

            debugPrint('FCM TOKEN SAVED => users/${user.uid}');
          } else {
            debugPrint('FCM SKIPPED => users/${user.uid} does not exist');
          }
        }
      }
    });

    // Ø·Ø¨Ø§Ø¹Ø© Ø§Ù„ØªÙˆÙƒÙ† Ù„Ù„Ø¯ÙŠÙ†Ø§Ø¬ (Ø§Ø®ØªÙŠØ§Ø±ÙŠ)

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
    DeepLinkService().initialize();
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
            builder: (context, child) =>
                _buildResponsiveWrapper(context, child!),
            home: const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        final user = snapshot.data;
        final navKey = DeepLinkService.getKeyForUser(user?.uid);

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
              BlocProvider(create: (_) => DiabeticChartCubit()),
            ],
            child: MaterialApp(
              navigatorKey: navKey,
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
              builder: (context, child) => UpdateGate(
                navigatorKey: navKey,
                child: _buildResponsiveWrapper(context, child!),
              ),
              routes: AppRoutes.routes,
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
                if (settings.name == DiabeticChartScreen.route) {
                  return MaterialPageRoute(
                    builder: (_) => const DiabeticChartScreen(),
                    settings: settings,
                  );
                }
                if (settings.name == DiabeticChartsScreen.route) {
                  return MaterialPageRoute(
                    builder: (_) => const DiabeticChartsScreen(),
                    settings: settings,
                  );
                }
                if (settings.name == DiabeticReportDetailsScreen.route) {
                  return MaterialPageRoute(
                    builder: (_) => const DiabeticReportDetailsScreen(),
                    settings: settings,
                  );
                }
                return null;
              },
              home: user == null
                  ? (_onboardingDone ? LoginScreen() : OnboardingScreen())
                  : HomeDecider(uid: user.uid),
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
        textScaleFactor: MediaQuery.of(context).textScaleFactor.clamp(0.8, 1.2),
      ),
      child: child,
    );
  }
}
