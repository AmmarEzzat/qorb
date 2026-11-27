// lib/Screens/organization/organization_docrors_screen.dart
//
// كل دكاترة المؤسسة مع شروطهم (سعر الكشف + الأيام + المواعيد). المؤسسة هي اللي
// بتحددها وبتعدّلها من هنا. مفيش سعر افتراضي مخترَع ولا جدول من حساب الدكتور.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/organization/widget/assignment_terms_form.dart';
import 'package:shafy/features/organization/model/organization_model.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/organization/view_model/organization_state.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/auth_state.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/appoinment_format.dart';
import 'package:shafy/utils/dialog_utils.dart';

class OrganizationDoctorsScreen extends StatefulWidget {
  static const String route = "OrganizationDoctorsScreen";
  const OrganizationDoctorsScreen({super.key});

  @override
  State<OrganizationDoctorsScreen> createState() =>
      _OrganizationDoctorsScreenState();
}

class _OrganizationDoctorsScreenState extends State<OrganizationDoctorsScreen> {
  // بروفايل الدكتور (التخصص + النقابة) بيتقرا مرة واحدة لكل دكتور
  final Map<String, Future<DocumentSnapshot<Map<String, dynamic>>>> _users = {};

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'OrganizationDoctorsScreen',
      screenClass: 'OrganizationDoctorsScreen',
    );
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> _userFuture(String id) {
    return _users.putIfAbsent(
      id,
          () => FirebaseFirestore.instance.collection('users').doc(id).get(),
    );
  }

  String _daysLabel(List<String> codes) {
    final names = kWeekDays
        .where((d) => codes.contains(d.key))
        .map((d) => d.value)
        .toList();
    return names.join(' · ');
  }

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
              Icon(Icons.support_agent, size: 13, color: Colors.purple.shade300),
              const SizedBox(width: 4),
              Text("أسيستنت: ${a['assistantName']}",
                  style: TextStyle(
                      fontSize: 11.5,
                      color: Colors.purple.shade400,
                      fontWeight: FontWeight.w500)),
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
        final orgId = context.read<AuthCubit>().currentUser?.organizationId ??
            context.read<OrganizationCubit>().myOrganization?.id;

        return SafeArea(
          child: Scaffold(
            backgroundColor: const Color(0xFFF4F6F8),
            appBar: AppBar(
              backgroundColor: AppColors.blueColor,
              iconTheme: const IconThemeData(color: Colors.white),
              centerTitle: true,
              title: Text("كل الدكاترة", style: AppStyles.semi20white),
            ),
            body: (orgId == null || orgId.isEmpty)
                ? const Center(child: Text("لا توجد مؤسسة مرتبطة بهذا الحساب"))
                : BlocListener<OrganizationCubit, OrganizationState>(
              listener: (context, state) {
                if (state is OrganizationLoading) {
                  DialogUtils.showLoading(
                      context: context, message: "جاري التنفيذ...");
                } else {
                  DialogUtils.hideLoading(context);
                }
                if (state is OrganizationActionSuccess) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(state.message),
                      backgroundColor: Colors.green));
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
              child: _list(orgId),
            ),
          ),
        );
      },
    );
  }

  Widget _list(String orgId) {
    return StreamBuilder<QuerySnapshot>(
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
                style: const TextStyle(color: Colors.red)),
          );
        }

        final items = (snapshot.data?.docs ?? const [])
            .map((d) => DoctorClinicAssignmentModel.fromJson(
            d.data() as Map<String, dynamic>, d.id))
            .toList();

        if (items.isEmpty) return _emptyState();

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          itemBuilder: (context, i) => _doctorCard(items[i], orgId),
        );
      },
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text("لا يوجد دكاترة منضمين حالياً",
              style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 16,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              "بمجرد قبول الدكاترة للدعوات التي أرسلتها، سيظهرون هنا.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.mail_outline, color: Colors.white),
            label: const Text("اذهب لإرسال دعوات",
                style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.blueColor, elevation: 0),
          ),
        ],
      ),
    );
  }

  Widget _doctorCard(DoctorClinicAssignmentModel a, String orgId) {
    final hasTerms = a.consultationFee > 0 &&
        a.workingDays.isNotEmpty &&
        a.startTime.isNotEmpty &&
        a.endTime.isNotEmpty;

    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: _userFuture(a.doctorId),
      builder: (context, userSnap) {
        final user = userSnap.data?.data();
        final specialization = (user?['specialization'] ?? '').toString();
        final license = (user?['licenseNumber'] ?? '').toString();

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.blueColor.withValues(alpha: 0.1),
                    child: Icon(Icons.medical_services_outlined,
                        color: AppColors.blueColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("د. ${a.doctorName}",
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                        if (specialization.isNotEmpty)
                          Text(specialization,
                              style: TextStyle(
                                  color: AppColors.blueColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600)),
                        Text("${a.branchName} — ${a.clinicName}",
                            style: TextStyle(
                                color: Colors.grey.shade600, fontSize: 13)),
                        _assistantInfo(a.doctorId),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: "إزالة الدكتور من المؤسسة",
                    icon: const Icon(Icons.person_off_outlined,
                        color: Colors.red, size: 22),
                    onPressed: () => DialogUtils.showDeleteConfirm(
                      context: context,
                      message:
                      "هل أنت متأكد من إزالة د. ${a.doctorName} من هذه العيادة؟",
                      onConfirm: () => context
                          .read<OrganizationCubit>()
                          .removeDoctorFromOrganization(
                        assignmentId: a.id,
                        doctorId: a.doctorId,
                        organizationId: orgId,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              if (license.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.badge_outlined,
                          size: 14, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text("نقابة: $license",
                          style: TextStyle(
                              color: Colors.grey.shade700, fontSize: 13)),
                    ],
                  ),
                ),
              if (hasTerms) _termsView(a) else _missingTerms(a),
            ],
          ),
        );
      },
    );
  }

  /// الشروط الحالية + زرار التعديل
  Widget _termsView(DoctorClinicAssignmentModel a) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.calendar_today_outlined,
                size: 14, color: Colors.grey),
            const SizedBox(width: 6),
            Expanded(
              child: Text(_daysLabel(a.workingDays),
                  style:
                  TextStyle(color: Colors.grey.shade700, fontSize: 13)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(Icons.access_time, size: 14, color: Colors.grey),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                "${formatTimeAr(a.startTime)} - ${formatTimeAr(a.endTime)}"
                    " • كشف كل ${a.appointmentDuration} دقيقة",
                style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text("${a.consultationFee.toStringAsFixed(0)} ج",
                  style: TextStyle(
                      color: Colors.green.shade700,
                      fontSize: 13,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            onPressed: () => showEditAssignmentTermsSheet(context, a),
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: const Text("تعديل الشروط"),
          ),
        ),
      ],
    );
  }

  /// دكتور من غير شروط: مفيش سعر ولا جدول، فمش هيقدر مريض يحجز عنده.
  Widget _missingTerms(DoctorClinicAssignmentModel a) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded,
                  color: Colors.orange.shade800, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "لسه مفيش سعر ولا مواعيد للدكتور ده، فالمرضى مش هيقدروا يحجزوا عنده.",
                  style: TextStyle(
                      color: Colors.orange.shade900, fontSize: 12.5, height: 1.4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.blueColor,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => showEditAssignmentTermsSheet(context, a),
              icon: const Icon(Icons.tune_rounded, color: Colors.white, size: 18),
              label: const Text("تحديد الشروط",
                  style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}