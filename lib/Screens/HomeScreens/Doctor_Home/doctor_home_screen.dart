import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/clinic_financial_dashboard_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_appointment_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_profile/doctor_drawer.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/patient_record_list_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/widget/doctor_today_widgets.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/widget/shimer_box.dart';
import 'package:shafy/Screens/assistant/today_queue_screen.dart';
import 'package:shafy/Screens/auth/application_review_screen.dart';
import 'package:shafy/Screens/clinics/manage_clinics_screen.dart';
import 'package:shafy/WritePrescription/WritePrescriptionScreen.dart';
import 'package:shafy/core/server/access_evaluator.dart';
import 'package:shafy/core/server/collections.dart';
import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/assistant/model/assistnt_model.dart';
import 'package:shafy/features/assistant/view_model/assistant_cupit.dart';
import 'package:shafy/features/clinics/model/doctor_clinic_model.dart';
import 'package:shafy/features/clinics/view_model/clinics_cubit.dart'
    show fetchDoctorClinics;
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/auth_state.dart';
import 'package:shafy/features/view_model/record_state.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/drug_database_helper.dart';
import 'package:shafy/widget/doctor_clinics_section.dart';
import 'package:shafy/widget/home_action_grid.dart';
import 'package:shafy/widget/once_stream_builder.dart';

class DoctorHomeScreen extends StatefulWidget {
  static String route = "DoctorHomeScreen";
  const DoctorHomeScreen({super.key});

  @override
  State<DoctorHomeScreen> createState() => _DoctorHomeScreenState();
}

class _DoctorHomeScreenState extends State<DoctorHomeScreen>
    with WidgetsBindingObserver {
  AppLocalizations get l10n => AppLocalizations.of(context)!;

  String get _today => DateTime.now().toString().substring(0, 10);
  Timer? _periodicTimer;

  // الـ stream بيتعمل مرة واحدة لكل uid (مش في initState) عشان لو الـ uid
  // مكانش جاهز وقتها ما نفضلش على السبينر للأبد.
  Stream<DocumentSnapshot<Map<String, dynamic>>>? _userStream;
  String? _streamUid;

  // عيادات الدكتور المستقل + العيادة المختارة حالياً للفلترة
  List<DoctorClinicModel> _clinics = [];
  String? _clinicsLoadedForUid;
  String? _selectedClinicId; // null = كل العيادات

  Stream<DocumentSnapshot<Map<String, dynamic>>> _userStreamFor(String uid) {
    if (_userStream == null || _streamUid != uid) {
      _streamUid = uid;
      _userStream = FirebaseFirestore.instance
          .collection(AppCollections.users)
          .doc(uid)
          .snapshots();
    }
    return _userStream!;
  }

  void _ensureClinicsLoaded(String uid, bool isIndependent) {
    if (!isIndependent || _clinicsLoadedForUid == uid) return;
    _clinicsLoadedForUid = uid;
    fetchDoctorClinics(uid, onlyActive: false).then((list) {
      if (!mounted) return;
      setState(() {
        _clinics = list;
        if (_selectedClinicId != null &&
            !list.any((c) => c.id == _selectedClinicId)) {
          _selectedClinicId = null;
        }
      });
    }).catchError((_) {});
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // فحص دوري كل دقيقة لإعادة تقييم الاشتراك وقت انتهائه (للدكتور المستقل)
    _periodicTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });

    FirebaseAnalytics.instance.logScreenView(
      screenName: 'DoctorHomeScreen',
      screenClass: 'DoctorHomeScreen',
    );
    context.read<AuthCubit>().getCurrentUser();
    context.read<RecordsCubit>().getDoctorRecords();
    context.read<AppointmentCubit>().getDoctorAppointments();

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      context.read<AssistantCubit>().syncTodayAppointmentsToQueue(uid);
      DrugDatabaseHelper.checkAndImportData();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // فور الرجوع من الـ Background أو فتح القفل، يتم إعادة التقييم فوراً
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _periodicTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        final user = context.read<AuthCubit>().currentUser;
        final uid = FirebaseAuth.instance.currentUser?.uid ?? user?.uid ?? '';

        if (uid.isEmpty) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _userStreamFor(uid),
          builder: (context, userSnap) {
            if (userSnap.hasError) {
              return const Scaffold(
                body: Center(child: Text('حدث خطأ في تحميل بيانات المستخدم')),
              );
            }

            if (!userSnap.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (!userSnap.data!.exists) {
              return const Scaffold(
                body: Center(child: Text('بيانات المستخدم غير موجودة')),
              );
            }

            final uData = userSnap.data!.data() ?? {};
            final orgId =
                (uData['organizationId'] ?? user?.organizationId ?? '')
                    .toString();

            // دكتور المؤسسة: HomeDecider فحص اشتراك المؤسسة بالفعل
            // دكتور مستقل: نفحص اشتراكه هنا
            if (orgId.isEmpty) {
              final decision = AccessEvaluator.evaluate(data: uData);
              if (!decision.canAccessHome) {
                return ApplicationReviewScreen(
                  applicationStatus: decision.isExpired
                      ? 'expired'
                      : decision.applicationStatus,
                  isApproved: decision.isApproved,
                  isActive: decision.isActive,
                  rejectionReason: decision.rejectionReason,
                  role: 'doctor',
                  subscriptionEndDate: decision.subscriptionEndDate,
                );
              }
            }

            return _buildHome(context, uid);
          },
        );
      },
    );
  }

  Widget _buildHome(BuildContext context, String uid) {
    final user = context.read<AuthCubit>().currentUser;
    final isIndependent = (user?.organizationId ?? '').isEmpty;
    _ensureClinicsLoaded(uid, isIndependent);

    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final deepBlue = Color.lerp(AppColors.blueColor, Colors.black, 0.26)!;
    final doctorPrice = user?.consultationPrice ?? 0.0;

    String? selectedClinicName;
    if (_selectedClinicId != null) {
      for (final c in _clinics) {
        if (c.id == _selectedClinicId) {
          selectedClinicName = c.name;
          break;
        }
      }
    }

    return Scaffold(
      drawer: DoctorDrawer(),
      resizeToAvoidBottomInset: false,
      backgroundColor: const Color(0xFFF4F7FB),
      body: BlocBuilder<AppointmentCubit, AppointmentState>(
        builder: (context, aptState) {
          final allAppointments = aptState is AppointmentSuccess
              ? aptState.appointments
              : const <AppointmentModel>[];

          final appointmentsById = <String, AppointmentModel>{
            for (final a in allAppointments) a.id: a,
          };

          final todayAppointments = allAppointments.where((a) {
            if (a.date != _today) return false;
            if (_selectedClinicId != null && a.clinicId != _selectedClinicId) {
              return false;
            }
            return true;
          }).toList();

          // حجوزات اليوم من التطبيق فقط (بدون الحجوزات اليدوية وبدون الملغي)
          final todayAppBookingsCount = todayAppointments
              .where((a) => a.status != 'cancelled' && isAppBooking(a))
              .length;
          final todayWalkInsCount = todayAppointments
              .where((a) => a.status != 'cancelled' && !isAppBooking(a))
              .length;

          // أرباح اليوم للكشوفات المكتملة فقط (completed / done)
          double todayCompletedRevenue = 0;
          int todayCompletedCount = 0;
          for (final a in todayAppointments) {
            if (isCompletedAppointment(a)) {
              todayCompletedCount++;
              todayCompletedRevenue += resolveAppointmentFee(
                a,
                clinics: _clinics,
                doctorPrice: doctorPrice,
              );
            }
          }

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ━━━ Header + Floating StatCards ━━━
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // خلفية متدرجة منحنية تنتهي تلقائياً خلف الكروت الطافية
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      bottom: 44,
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.blueColor,
                              Color.lerp(AppColors.blueColor, deepBlue, 0.5)!,
                              deepBlue,
                            ],
                          ),
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(36),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(36),
                          ),
                          child: Stack(
                            children: [
                        Positioned(
                          top: -40,
                          right: -35,
                          child: _DecorCircle(
                            size: 160,
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        Positioned(
                          bottom: -35,
                          left: -40,
                          child: _DecorCircle(
                            size: 140,
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                        Positioned(
                          top: 65,
                          left: 35,
                          child: _DecorCircle(
                            size: 72,
                            color: AppColors.greenColor.withValues(alpha: 0.16),
                          ),
                        ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // محتوى الهيدر + الكروت الطافية
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        const SizedBox(height: 8),
                        // Top bar: Menu + Brand badge
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Builder(
                              builder: (ctx) => Material(
                                color: Colors.white.withValues(alpha: 0.16),
                                shape: const CircleBorder(),
                                child: InkWell(
                                  onTap: () => Scaffold.of(ctx).openDrawer(),
                                  customBorder: const CircleBorder(),
                                  child: Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color:
                                            Colors.white.withValues(alpha: 0.28),
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.menu_rounded,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 22,
                                    height: 22,
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: Image.asset(
                                      'assets/images/qorb icon.png',
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.health_and_safety_rounded,
                                        size: 14,
                                        color: AppColors.blueColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    l10n.appName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        // Doctor Profile Info (مطابق لهيدر شاشة الدكتور في اللاندينج)
                        if (user == null)
                          Row(
                            children: [
                              ShimmerBox(
                                width: 58,
                                height: 58,
                                borderRadius: BorderRadius.circular(29),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const ShimmerBox(width: 120, height: 14),
                                  const SizedBox(height: 8),
                                  ShimmerBox(
                                    width: 140,
                                    height: 24,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ],
                              ),
                            ],
                          )
                        else
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(2.5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.16),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: CircleAvatar(
                                  radius: 28,
                                  backgroundColor: Colors.white,
                                  child: user.photoUrl != null
                                      ? ClipOval(
                                          child: Image.network(
                                            user.photoUrl!,
                                            width: 56,
                                            height: 56,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) =>
                                                const Icon(
                                              Icons.medical_services_outlined,
                                              color: AppColors.blueColor,
                                              size: 26,
                                            ),
                                          ),
                                        )
                                      : const Icon(
                                          Icons.medical_services_outlined,
                                          color: AppColors.blueColor,
                                          size: 26,
                                        ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isAr
                                          ? 'أهلاً د. ${user.name}'
                                          : 'Welcome Dr. ${user.name}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        height: 1.2,
                                      ),
                                    ),
                                    if ((user.specialization ?? '')
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 5),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.16),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.25),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.verified_rounded,
                                              color: Color(0xFF6CF0CB),
                                              size: 13,
                                            ),
                                            const SizedBox(width: 5),
                                            Flexible(
                                              child: Text(
                                                user.specialization ?? '',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),

                        if (isIndependent && _clinics.length > 1) ...[
                          const SizedBox(height: 14),
                          DoctorClinicFilterChips(
                            clinics: _clinics,
                            selectedClinicId: _selectedClinicId,
                            onChanged: (id) =>
                                setState(() => _selectedClinicId = id),
                          ),
                        ],

                        const SizedBox(height: 18),

                        // ━━━ كارتين الإحصائيات الطافيين: حجز اليوم + جنيه (مكتمل فقط) ━━━
                        Row(
                          children: [
                            Expanded(
                              child: DoctorScheduleStatCard(
                                value: '$todayAppBookingsCount',
                                label: isAr ? 'حجز اليوم' : "Today's Bookings",
                                subtitle: todayWalkInsCount > 0
                                    ? 'من التطبيق · +$todayWalkInsCount يدوي'
                                    : (isAr ? 'حجوزات التطبيق' : 'App bookings'),
                                icon: Icons.event_available_rounded,
                                color: AppColors.blueColor,
                                onTap: () => Navigator.pushNamed(
                                  context,
                                  DoctorAppointmentsScreen.route,
                                  arguments: {
                                    'onlyToday': true,
                                    'appOnly': true,
                                    if (_selectedClinicId != null)
                                      'clinicId': _selectedClinicId,
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DoctorScheduleStatCard(
                                value: formatMoneyEgp(todayCompletedRevenue),
                                label: isAr ? 'جنيه' : 'EGP',
                                subtitle: '$todayCompletedCount كشف مكتمل',
                                icon: Icons.account_balance_wallet_outlined,
                                color: const Color(0xFF0E8466),
                                onTap: () => Navigator.pushNamed(
                                  context,
                                  ClinicFinancialDashboardScreen.route,
                                  arguments: {
                                    'period': 'today',
                                    if (_selectedClinicId != null)
                                      'clinicId': _selectedClinicId,
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // ━━━ قائمة الانتظار الحية + كارت «بعد الكشف / اكتب الروشتة» ━━━
            OnceStreamBuilder<QuerySnapshot>(
              identity: 'queue_${uid}_$_today',
              createStream: () => FirebaseFirestore.instance
                  .collection('queue')
                  .where('doctorId', isEqualTo: uid)
                  .where('date', isEqualTo: _today)
                  .snapshots(),
              builder: (_, snap) {
                final docs = snap.data?.docs ?? const [];
                final allQueue = <QueueModel>[];
                for (final doc in docs) {
                  try {
                    allQueue.add(
                      QueueModel.fromJson(
                        doc.data() as Map<String, dynamic>,
                        doc.id,
                      ),
                    );
                  } catch (_) {}
                }

                final filteredQueue = _selectedClinicId == null
                    ? allQueue
                    : allQueue
                        .where((q) => q.clinicId == _selectedClinicId)
                        .toList();

                // المريض الجاري الكشف عليه الآن (لتوجيه كارت «اكتب الروشتة»)
                QueueModel? currentItem;
                for (final q in filteredQueue) {
                  if (q.status == 'in_consultation') {
                    currentItem = q;
                    break;
                  }
                }
                final currentApt = (currentItem?.appointmentId != null)
                    ? appointmentsById[currentItem!.appointmentId]
                    : null;
                final canDirectRx = isRegisteredAppPatient(currentApt);

                void openQueue() {
                  Navigator.pushNamed(
                    context,
                    TodayQueueScreen.route,
                    arguments: {
                      'doctorId': uid,
                      if (_selectedClinicId != null)
                        'clinicId': _selectedClinicId,
                    },
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DoctorTodayQueuePreview(
                      queueItems: filteredQueue,
                      appointmentsById: appointmentsById,
                      showClinicBadge:
                          _clinics.length > 1 && _selectedClinicId == null,
                      selectedClinicName: selectedClinicName,
                      onViewAll: openQueue,
                      onItemTap: (_) => openQueue(),
                    ),
                    const SizedBox(height: 14),
                    if (canDirectRx && currentApt != null)
                      DoctorWritePrescriptionCta(
                        currentPatientName: currentItem?.patientName,
                        isDirectPatient: true,
                        onTap: () => Navigator.pushNamed(
                          context,
                          WritePrescriptionScreen.route,
                          arguments: {
                            'patientId': currentApt.patientId,
                            'patientName': currentApt.patientName,
                          },
                        ),
                      ),
                  ],
                );
              },
            ),

            const SizedBox(height: 16),

            // ━━━ بانر لوحة أرباح وتقارير العيادة ━━━
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  onTap: () {
                    Navigator.pushNamed(
                      context,
                      ClinicFinancialDashboardScreen.route,
                      arguments: {
                        if (_selectedClinicId != null)
                          'clinicId': _selectedClinicId,
                      },
                    );
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.teal.withValues(alpha: 0.22),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Colors.teal.shade400,
                                Colors.teal.shade700,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.analytics_outlined,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "لوحة أرباح وتقارير العيادة",
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                "متابعة دخل الكشوفات المكتملة وأعداد المرضى بالرسوم البيانية",
                                style: TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Colors.teal.shade50,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: Colors.teal.shade700,
                            size: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 6),

            // ━━━ العيادات (دكتور مستقل) ━━━
            if (isIndependent) DoctorClinicsSection(uid: uid),

            // ━━━ اختصارات ━━━
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: Text(
                isAr ? 'الاختصارات السريعة' : 'Quick Actions',
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: HomeActionGrid(
                actions: [
                  HomeAction(
                    icon: Icons.event_note_rounded,
                    label: l10n.appointments,
                    color: AppColors.blueColor,
                    onTap: () => Navigator.pushNamed(
                      context,
                      DoctorAppointmentsScreen.route,
                      arguments: {
                        if (_selectedClinicId != null)
                          'clinicId': _selectedClinicId,
                      },
                    ),
                  ),
                  HomeAction(
                    icon: Icons.queue_rounded,
                    label: 'قائمة الانتظار اليوم',
                    color: Colors.orange.shade700,
                    onTap: () => Navigator.pushNamed(
                      context,
                      TodayQueueScreen.route,
                      arguments: {
                        'doctorId': uid,
                        if (_selectedClinicId != null)
                          'clinicId': _selectedClinicId,
                      },
                    ),
                  ),
                  if (isIndependent)
                    HomeAction(
                      icon: Icons.local_hospital_outlined,
                      label: 'عياداتي',
                      color: AppColors.greenColor,
                      onTap: () => Navigator.pushNamed(
                        context,
                        ManageClinicsScreen.route,
                      ),
                    ),
                  HomeAction(
                    icon: Icons.folder_shared_outlined,
                    label: l10n.viewallprescriptions,
                    color: Colors.indigo,
                    onTap: () => Navigator.pushNamed(
                      context,
                      PatientRecordsListScreen.route,
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: bottomPad + AppSizes.h(3)),
          ],
        ),
      );
        },
      ),
    );
  }
}

class _DecorCircle extends StatelessWidget {
  final double size;
  final Color color;

  const _DecorCircle({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
