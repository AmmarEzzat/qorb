import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/clinic_financial_dashboard_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_appointment_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_profile/doctor_drawer.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/patient_record_list_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/widget/shimer_box.dart';
import 'package:shafy/Screens/SharedPrescriptions/SharedPrescriptionsScreen.dart';
import 'package:shafy/Screens/organization/doctor_organization_invitations_screen.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/assistant/view_model/assistant_cupit.dart';
import 'package:shafy/features/view_model/record_state.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/app_text_styles.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/auth_state.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/widget/once_stream_builder.dart';
import 'package:shafy/widget/stat_card.dart';
import 'package:shafy/Screens/assistant/today_queue_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/search_patient_screen.dart';
import 'package:shafy/utils/drug_database_helper.dart';

class DoctorHomeScreen extends StatefulWidget {
  static String route = "DoctorHomeScreen";
  const DoctorHomeScreen({super.key});

  @override
  State<DoctorHomeScreen> createState() => _DoctorHomeScreenState();
}


class _DoctorHomeScreenState extends State<DoctorHomeScreen> {
  AppLocalizations get l10n => AppLocalizations.of(context)!;

  String get _today => DateTime.now().toString().substring(0, 10);

  @override
  void initState() {
    super.initState();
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
      // التحقق من قاعدة بيانات الأدوية واستيرادها في الخلفية
      DrugDatabaseHelper.checkAndImportData();
    }
  }

  @override
  Widget build(BuildContext context) {

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        final user = context.read<AuthCubit>().currentUser;
        final uid = FirebaseAuth.instance.currentUser?.uid ??
            user?.uid ??
            '';
        final email = (user?.email ?? '').toLowerCase();

        return SafeArea(
          child: Scaffold(
            drawer: DoctorDrawer(),
            resizeToAvoidBottomInset: false,
            backgroundColor: Colors.grey.shade100,
            body: SingleChildScrollView(
              child: Column(
                children: [
                  // Header
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.only(
                      bottom: AppSizes.h(0.2),
                      left: AppSizes.w(3),
                      right: AppSizes.w(3),
                      top: AppSizes.h(2),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.blueColor,
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(AppSizes.radiusXXL),
                        bottomRight: Radius.circular(AppSizes.radiusXXL),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Builder(
                              builder: (context) => InkWell(
                                onTap: () => Scaffold.of(context).openDrawer(),
                                child: Icon(Icons.menu,
                                    color: Colors.white, size: AppSizes.iconLG),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: AppSizes.h(2.4)),
                        Center(
                          // لسه اليوزر مجاش من AuthCubit؟ اعرض Skeleton بدل حقول فاضية
                          child: user == null
                              ? Column(
                            children: [
                              ShimmerBox(
                                width: AppSizes.avatarLG * 2,
                                height: AppSizes.avatarLG * 2,
                                borderRadius:
                                BorderRadius.circular(AppSizes.avatarLG),
                              ),
                              SizedBox(height: AppSizes.h(1.5)),
                              ShimmerBox(width: 140, height: 18),
                              SizedBox(height: AppSizes.h(0.5)),
                              ShimmerBox(width: 100, height: 14),
                              SizedBox(height: AppSizes.h(0.8)),
                              ShimmerBox(
                                width: 90,
                                height: 26,
                                borderRadius:
                                BorderRadius.circular(AppSizes.radiusXL),
                              ),
                            ],
                          )
                              : Column(
                            children: [
                              CircleAvatar(
                                radius: AppSizes.avatarLG,
                                backgroundColor: Colors.white,
                                child: user.photoUrl != null
                                    ? ClipOval(
                                  child: Image.network(
                                    user.photoUrl!,
                                    width: AppSizes.avatarLG * 2,
                                    height: AppSizes.avatarLG * 2,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) =>
                                        Icon(Icons.medical_services_outlined,
                                            color: AppColors.blueColor,
                                            size: AppSizes.iconXL),
                                  ),
                                )
                                    : Icon(Icons.medical_services_outlined,
                                    color: AppColors.blueColor,
                                    size: AppSizes.iconXL),
                              ),
                              SizedBox(height: AppSizes.h(1.5)),
                              Text(
                                "Dr. ${user.name}",
                                style: AppStyles.semi20white,
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: AppSizes.h(0.5)),
                              Text(
                                "د. ${user.name}",
                                style: AppStyles.w800white
                                    .copyWith(color: Colors.white.withOpacity(0.9)),
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: AppSizes.h(0.8)),
                              Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: AppSizes.spaceMD,
                                    vertical: AppSizes.spaceXS),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(AppSizes.radiusXL),
                                ),
                                child: Text(
                                  user.specialization ?? '',
                                  style: AppStyles.w800white.copyWith(fontSize: AppSizes.md),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: AppSizes.h(1.5)),
                        // ━━━ بادچات: العيادات/المؤسسات اللي الدكتور شغال فيها فعليًا ━━━
                        if (uid.isNotEmpty)
                          OnceStreamBuilder<QuerySnapshot>(
                            identity: 'doctor_assignments_$uid',
                            createStream: () => FirebaseFirestore.instance
                                .collection('doctorClinicAssignments')
                                .where('doctorId', isEqualTo: uid)
                                .where('status', isEqualTo: 'accepted')
                                .snapshots(),
                            builder: (_, snap) {
                              final docs = snap.data?.docs ?? [];
                              if (docs.isEmpty) return const SizedBox();

                              return Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: AppSizes.w(4), vertical: AppSizes.spaceXS),
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.center, // ← توسيط البادجات
                                  children: docs.map((d) {
                                    final data = d.data() as Map<String, dynamic>;
                                    return Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.teal.shade50,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: Colors.teal.shade200),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.local_hospital_outlined,
                                              size: 14, color: Colors.teal),
                                          const SizedBox(width: 4),
                                          Flexible( // ← تأمين النص من الـ Overflow
                                            child: Text(
                                                "${data['branchName'] ?? ''} — ${data['clinicName'] ?? ''}",
                                                style: const TextStyle(color: Colors.teal, fontSize: 15),
                                                overflow: TextOverflow.ellipsis),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                              );
                            },
                          ),

                        SizedBox(height: AppSizes.h(1.5)),
                        // ━━━ بانر لوحة أرباح وتقارير العيادة ━━━
                        GestureDetector(
                          onTap: () {
                            Navigator.pushNamed(
                                context, ClinicFinancialDashboardScreen.route);
                          },
                          child: Container(
                            padding: EdgeInsets.all(AppSizes.spaceMD),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius:
                                  BorderRadius.circular(AppSizes.radiusXL),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.08),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.teal.shade50,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.analytics_outlined,
                                      color: Colors.teal, size: 24),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "لوحة أرباح وتقارير العيادة 📊",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: AppColors.blueColor,
                                        ),
                                      ),
                                      Text(
                                        "متابعة دخل الكشوفات وأعداد المرضى بالرسوم البيانية",
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.arrow_forward_ios,
                                    color: Colors.teal, size: 16),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: AppSizes.h(5)),

                      ],

                    ),

                  ),

                  // ━━━ بانر: دعوة معلّقة من مؤسسة طبية ━━━
                  // ده اللي بيفرّق بصريًا بين حساب مستقل وحساب هيتحول
                  // لمؤسسي — بيظهر بس لو فعلاً فيه دعوة مستنية رد.
                  if (email.isNotEmpty)
                    OnceStreamBuilder<QuerySnapshot>(
                      identity: 'org_invites_$email',
                      createStream: () => FirebaseFirestore.instance
                          .collection('organizationInvitations')
                          .where('targetEmail', isEqualTo: email)
                          .where('status', isEqualTo: 'pending')
                          .snapshots(),
                      builder: (_, snap) {
                        final count = snap.data?.docs.length ?? 0;
                        if (count == 0) return const SizedBox();

                        return GestureDetector(
                          onTap: () => Navigator.pushNamed(
                              context, DoctorOrganizationInvitationsScreen.route),
                          child: Container(
                            margin: EdgeInsets.symmetric(
                                horizontal: AppSizes.w(5), vertical: AppSizes.spaceSM),
                            padding: EdgeInsets.all(AppSizes.spaceLG),
                            decoration: BoxDecoration(
                              color: Colors.indigo.shade50,
                              borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                              border: Border.all(color: Colors.indigo.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.local_hospital_outlined,
                                    color: Colors.indigo, size: AppSizes.iconMD),
                                AppSpacing.wMD,
                                Expanded(
                                  child: Text("$count دعوة من مؤسسة طبية بانتظار ردك",
                                      style: TextStyle(
                                          color: Colors.indigo, fontWeight: FontWeight.bold)),
                                ),
                                Icon(Icons.arrow_forward_ios,
                                    color: Colors.indigo, size: AppSizes.iconSM),
                              ],
                            ),
                          ),
                        );
                      },
                    ),



                  // ━━━ StatCards ━━━

                  BlocBuilder<RecordsCubit, RecordsState>(
                    builder: (context, recordState) {
                      final total = recordState is RecordsSuccess
                          ? recordState.records.length.toString()
                          : '0';

                      return Transform.translate(
                        offset: const Offset(0, -30),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              StatCard(
                                number: total,
                                label: l10n.prescriptions,
                                icon: Icons.description_outlined,
                                color: AppColors.blueColor,
                              ),
                              BlocBuilder<AppointmentCubit, AppointmentState>(
                                builder: (context, aptState) {
                                  int count = 0;
                                  if (aptState is AppointmentSuccess) {
                                    count = aptState.appointments
                                        .where((a) => a.date == _today)
                                        .length;
                                  }
                                  return StatCard(
                                    number: count.toString(),
                                    label: l10n.today,
                                    icon: Icons.today_outlined,
                                    color: AppColors.greenColor,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),


                  OnceStreamBuilder<QuerySnapshot>(
                    identity: 'shared_$uid',
                    createStream: () => FirebaseFirestore.instance
                        .collection('shared_prescriptions')
                        .where('toDoctorId', isEqualTo: uid)
                        .where('status', isEqualTo: 'pending')
                        .snapshots(),
                    builder: (_, snap) {
                      final count = snap.data?.docs.length ?? 0;
                      if (count == 0) return const SizedBox();

                      return GestureDetector(
                        onTap: () =>
                            Navigator.pushNamed(context, SharedPrescriptionsScreen.route),
                        child: Container(
                          margin: EdgeInsets.symmetric(
                              horizontal: AppSizes.w(5), vertical: AppSizes.spaceSM),
                          padding: EdgeInsets.all(AppSizes.spaceLG),
                          decoration: BoxDecoration(
                              color: Colors.teal,
                              borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                              border: Border.all(color: Colors.teal)),
                          child: Row(
                            children: [
                              Icon(Icons.share_outlined, color: Colors.white, size: AppSizes.iconMD),
                              AppSpacing.wMD,
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text("$count روشتة مشاركة معك",
                                        style: AppTextStyles.h4.copyWith(color: Colors.white)),
                                    Text("من المرضى للمراجعة", style: AppTextStyles.bodySM.copyWith(color: AppColors.whiteColor)),
                                  ],
                                ),
                              ),
                              Icon(Icons.arrow_forward_ios,
                                  color: Colors.white, size: AppSizes.iconSM),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  // Queue Status Card (المصدر الوحيد بقى لعدد الانتظار)
                  OnceStreamBuilder<QuerySnapshot>(
                    identity: 'queue_${uid}_$_today',
                    createStream: () => FirebaseFirestore.instance
                        .collection('queue')
                        .where('doctorId', isEqualTo: uid)
                        .where('date', isEqualTo: _today)
                        .where('status', isEqualTo: 'waiting')
                        .snapshots(),
                    builder: (_, snap) {
                      final count = snap.data?.docs.length ?? 0;
                      if (count == 0) return const SizedBox();

                      return Container(
                        margin: EdgeInsets.symmetric(
                            horizontal: AppSizes.w(4), vertical: AppSizes.spaceSM),
                        padding: EdgeInsets.all(AppSizes.md),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                          border: Border.all(color: Colors.orange.shade300),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.people_outline, color: Colors.orange, size: AppSizes.iconLG),
                            AppSpacing.wMD,
                            Expanded(
                              child: Text("في الانتظار: $count مريض الآن",
                                  style: TextStyle(
                                    color: Colors.orange.shade700,
                                    fontWeight: FontWeight.bold,
                                    fontSize: AppSizes.md,
                                  )),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.pushNamed(
                                  context, TodayQueueScreen.route, arguments: uid),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceXS),
                                decoration: BoxDecoration(
                                    color: Colors.orange,
                                    borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
                                child: Text(l10n.view,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: AppSizes.sm,
                                      fontWeight: FontWeight.bold,
                                    )),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),


                  Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: AppSizes.w(4), vertical: AppSizes.spaceSM),
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pushNamed(context, PatientRecordsListScreen.route);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.blueColor,
                        elevation: 1,
                        padding: EdgeInsets.symmetric(vertical: AppSizes.spaceLG),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.folder_shared_outlined,
                              color: AppColors.blueColor, size: AppSizes.iconMD),
                          AppSpacing.wMD,
                          Expanded(
                            child: Text(l10n.viewallprescriptions,
                                style: AppStyles.semi16black
                                    .copyWith(color: AppColors.blueColor)),
                          ),
                          Icon(Icons.arrow_forward_ios,
                              color: AppColors.blueColor, size: AppSizes.iconSM),
                        ],

                      ),

                    ),

                  ),

                  SizedBox(height: AppSizes.h(1)),
                  Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: AppSizes.w(4), vertical: AppSizes.spaceSM),
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pushNamed(context, DoctorAppointmentsScreen.route);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.blueColor,
                        elevation: 1,
                        padding: EdgeInsets.symmetric(vertical: AppSizes.spaceLG),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.event_note,
                              color: AppColors.blueColor, size: AppSizes.iconMD),
                          AppSpacing.wMD,
                          Expanded(
                            child: Text(l10n.appointments,
                                style: AppStyles.semi16black
                                    .copyWith(color: AppColors.blueColor)),
                          ),
                          Icon(Icons.arrow_forward_ios,
                              color: AppColors.blueColor, size: AppSizes.iconSM),
                        ],

                      ),

                    ),

                  ),
                  SizedBox(height: AppSizes.h(2)),

                ],
              ),
            ),
          ),
        );
      },
    );
  }
}