
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/organization/view_model/organization_state.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/auth_state.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/dialog_utils.dart';

class OrganizationDoctorsScreen extends StatefulWidget {
  static const String route = "OrganizationDoctorsScreen";
  const OrganizationDoctorsScreen({super.key});

  @override
  State<OrganizationDoctorsScreen> createState() => _OrganizationDoctorsScreenState();
}

class _OrganizationDoctorsScreenState extends State<OrganizationDoctorsScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'OrganizationDoctorsScreen',
      screenClass: 'OrganizationDoctorsScreen',
    );
  }

  static const _dayLabels = {
    'SAT': 'سبت', 'SUN': 'أحد', 'MON': 'اتنين', 'TUE': 'تلات',
    'WED': 'أربع', 'THU': 'خميس', 'FRI': 'جمعة',
  };

  Widget _assistantInfo(String doctorId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('invitations')
          .where('doctorId', isEqualTo: doctorId)
          .where('status', isEqualTo: 'accepted')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox();
        }

        final a = snapshot.data!.docs.first.data() as Map<String, dynamic>;
        return Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              Icon(Icons.support_agent, size: 12, color: Colors.purple.shade300),
              const SizedBox(width: 4),
              Text("أسيستنت: ${a['assistantName']}",
                  style: TextStyle(fontSize: 11, color: Colors.purple.shade400, fontWeight: FontWeight.w500)),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, authState) {
        // ← محاولة جلب الـ orgId من الحساب، ولو لسه بيحمل جيبه من الكيوبت المخزن (حل مشكلة الشاشة الفاضية)
        final orgId = context.read<AuthCubit>().currentUser?.organizationId ??
            context.read<OrganizationCubit>().myOrganization?.id;

        return SafeArea(
          child: Scaffold(
            backgroundColor: Colors.grey.shade100,
            appBar: AppBar(
              backgroundColor: AppColors.blueColor,
              iconTheme: const IconThemeData(color: Colors.white),
              centerTitle: true,
              title: Text("كل الدكاترة", style: AppStyles.semi20white),
            ),
            body: orgId == null
                ? const Center(child: Text("لا توجد مؤسسة مرتبطة بهذا الحساب"))
                : BlocListener<OrganizationCubit, OrganizationState>(
              listener: (context, state) {
                if (state is OrganizationLoading) {
                  DialogUtils.showLoading(context: context, message: "جاري الإزالة...");
                } else {
                  DialogUtils.hideLoading(context);
                }
                if (state is OrganizationActionSuccess) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(state.message), backgroundColor: Colors.green));
                }
                if (state is OrganizationError) {
                  DialogUtils.showMessage(
                    context: context,
                    message: state.message,
                    title: "خطأ",
                    posActionName: "حسناً",
                  );
                }
              },
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('doctorClinicAssignments')
                    .where('organizationId', isEqualTo: orgId)
                    .where('status', isEqualTo: 'accepted')
                    .snapshots(),
                builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                      child: Text("خطأ في تحميل الدكاترة: ${snapshot.error}",
                          style: const TextStyle(color: Colors.red)));
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.people_outline, size: 80, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        Text("لا يوجد دكاترة منضمين حالياً",
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 40),
                          child: Text(
                            "بمجرد قبول الدكاترة للدعوات التي أرسلتها، سيظهرون هنا مع طاقمهم الطبي.",
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.mail_outline, color: Colors.white),
                          label: const Text("اذهب لإرسال دعوات", style: TextStyle(color: Colors.white)),
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.blueColor),
                        ),
                      ],
                    ),
                  );
                }

                return ListView(
                  padding: AppSpacing.cardPadding,
                  children: docs.map((doc) {
                    final d = doc.data() as Map<String, dynamic>;
                    final workingDays = List<String>.from(d['workingDays'] ?? []);
                    final daysLabel =
                    workingDays.map((c) => _dayLabels[c] ?? c).join('، ');

                    return FutureBuilder<DocumentSnapshot>(
                      // ← نجيب specialization/licenseNumber من بروفايل
                      // الدكتور نفسه، لأنها مش مخزّنة في الـ Assignment
                      future: FirebaseFirestore.instance
                          .collection('users')
                          .doc(d['doctorId'])
                          .get(),
                      builder: (context, userSnap) {
                        final userData =
                        userSnap.data?.data() as Map<String, dynamic>?;
                        final specialization = userData?['specialization'] ?? '';
                        final licenseNumber = userData?['licenseNumber'] ?? '';

                        return Container(
                          margin: AppSpacing.cardMarginBottom,
                          padding: AppSpacing.cardPadding,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: AppColors.blueColor.withOpacity(0.1),
                                    child: Icon(Icons.medical_services_outlined,
                                        color: AppColors.blueColor),
                                  ),
                                  AppSpacing.wMD,
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text("د. ${d['doctorName'] ?? ''}",
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold, fontSize: 16)),
                                        if (specialization.toString().isNotEmpty)
                                          Text(specialization,
                                              style: TextStyle(
                                                  color: AppColors.blueColor,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600)),
                                        Text(
                                            "${d['branchName'] ?? ''} — ${d['clinicName'] ?? ''}",
                                            style: TextStyle(
                                                color: Colors.grey.shade600, fontSize: 13)),
                                        _assistantInfo(d['doctorId']),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.person_off_outlined, color: Colors.red, size: 22),
                                    tooltip: "إزالة الدكتور من المؤسسة",
                                    onPressed: () {
                                      DialogUtils.showDeleteConfirm(
                                        context: context,
                                        message: "هل أنت متأكد من إزالة د. ${d['doctorName']} من هذه العيادة؟",
                                        onConfirm: () {
                                          context.read<OrganizationCubit>().removeDoctorFromOrganization(
                                            assignmentId: doc.id,
                                            doctorId: d['doctorId'],
                                            organizationId: orgId!,
                                          );
                                        },
                                      );
                                    },
                                  ),
                                ],
                              ),
                              AppSpacing.hMD,
                              const Divider(height: 1),
                              AppSpacing.hMD,
                              if (licenseNumber.toString().isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.badge_outlined, size: 14, color: Colors.grey),
                                      AppSpacing.wXS,
                                      Text("نقابة: $licenseNumber",
                                          style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                                    ],
                                  ),
                                ),
                              if (daysLabel.isNotEmpty) ...[
                                Row(
                                  children: [
                                    const Icon(Icons.calendar_today_outlined,
                                        size: 14, color: Colors.grey),
                                    AppSpacing.wXS,
                                    Expanded(
                                        child: Text(daysLabel,
                                            style: TextStyle(
                                                color: Colors.grey.shade700, fontSize: 13))),
                                  ],
                                ),
                                AppSpacing.hXS,
                                Row(
                                  children: [
                                    const Icon(Icons.access_time, size: 14, color: Colors.grey),
                                    AppSpacing.wXS,
                                    Text("${d['startTime'] ?? ''} - ${d['endTime'] ?? ''}",
                                        style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                                    const Spacer(),
                                    Container(
                                      padding:
                                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: Colors.green.shade50,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                          "${(((d['consultationFee'] ?? 0) as num).toDouble() > 0 ? ((d['consultationFee'] ?? 0) as num).toDouble() : ((userData?['consultationPrice'] ?? 150) as num).toDouble()).toStringAsFixed(0)} ج",
                                          style: TextStyle(
                                              color: Colors.green.shade700, fontSize: 12, fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ),
                              ] else ...[
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(child: _DoctorScheduleRow(doctorId: d['doctorId'])),
                                    Container(
                                      padding:
                                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: Colors.green.shade50,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                          "${(((d['consultationFee'] ?? 0) as num).toDouble() > 0 ? ((d['consultationFee'] ?? 0) as num).toDouble() : ((userData?['consultationPrice'] ?? 150) as num).toDouble()).toStringAsFixed(0)} ج",
                                          style: TextStyle(
                                              color: Colors.green.shade700, fontSize: 12, fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ));
      },
    );
  }
}

class _DoctorScheduleRow extends StatelessWidget {
  final String doctorId;
  const _DoctorScheduleRow({required this.doctorId});

  static const Map<String, String> _dayAr = {
    'Saturday': 'السبت',
    'Sunday': 'الأحد',
    'Monday': 'الاثنين',
    'Tuesday': 'الثلاثاء',
    'Wednesday': 'الأربعاء',
    'Thursday': 'الخميس',
    'Friday': 'الجمعة',
    'sat': 'السبت',
    'sun': 'الأحد',
    'mon': 'الاثنين',
    'tue': 'الثلاثاء',
    'wed': 'الأربعاء',
    'thu': 'الخميس',
    'fri': 'الجمعة',
  };

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('doctors')
          .doc(doctorId)
          .collection('schedule')
          .where('isWorking', isEqualTo: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Text("جدول العمل غير محدد بعد",
              style: TextStyle(fontSize: 12, color: Colors.grey));
        }

        final docs = snapshot.data!.docs;
        final days = docs
            .map((doc) => _dayAr[doc.id] ?? _dayAr[doc.id.toLowerCase()] ?? doc.id)
            .join('، ');

        return Row(
          children: [
            const Icon(Icons.calendar_month_outlined, size: 14, color: Colors.teal),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                days,
                style: const TextStyle(fontSize: 12, color: Colors.teal, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );
      },
    );
  }
}
