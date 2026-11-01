// lib/Screens/organization/browse_clinic_doctors_screen.dart
//
// آخر خطوة في تصفح المريض: مؤسسة → فرع → عيادة → هنا.
// تم التحديث لجلب البيانات الحقيقية من بروفايل الدكتور وجدول عمله الموحد.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_details_screen.dart';
import 'package:shafy/features/organization/model/organization_model.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';

class BrowseClinicDoctorsScreen extends StatefulWidget {
  static const String route = "BrowseClinicDoctorsScreen";
  const BrowseClinicDoctorsScreen({super.key});

  @override
  State<BrowseClinicDoctorsScreen> createState() => _BrowseClinicDoctorsScreenState();
}

class _BrowseClinicDoctorsScreenState extends State<BrowseClinicDoctorsScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'BrowseClinicDoctorsScreen',
      screenClass: 'BrowseClinicDoctorsScreen',
    );
  }

  Future<void> _openDoctor(
    BuildContext context,
    UserModel doctor, {
    required String assignmentId,
  }) async {
    Navigator.pushNamed(
      context,
      DoctorDetailsScreen.route,
      arguments: {
        'doctor': doctor,
        'assignmentId': assignmentId,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    final clinicId = args['clinicId'] as String;
    final clinicName = args['clinicName'] as String? ?? 'العيادة';

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: AppColors.greenColor,
          iconTheme: const IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Text(clinicName, style: AppStyles.semi20white),
        ),
        body: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('doctorClinicAssignments')
              .where('clinicId', isEqualTo: clinicId)
              .where('status', isEqualTo: 'accepted')
              .where('isActive', isEqualTo: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final docs = snapshot.data?.docs ?? [];
            
            return ListView(
              padding: AppSpacing.cardPadding,
              children: [
                // 1. قسم خدمات العيادة وأسعارها
                _ClinicServicesSection(clinicId: clinicId),
                
                if (docs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.person_off_outlined, size: 70, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          Text("لا يوجد دكاترة متاحين حاليًا",
                              style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                        ],
                      ),
                    ),
                  )
                else
                  ...docs.map((doc) {
                    final d = doc.data() as Map<String, dynamic>;
                    final doctorId = d['doctorId'] as String;

                    return FutureBuilder<DocumentSnapshot>(
                      future: FirebaseFirestore.instance.collection('users').doc(doctorId).get(),
                      builder: (context, userSnap) {
                        if (!userSnap.hasData) return const SizedBox(height: 100);
                        
                        final userData = userSnap.data!.data() as Map<String, dynamic>;
                        final doctor = UserModel.fromJson(userData, userSnap.data!.id);

                        return Container(
                          margin: AppSpacing.cardMarginBottom,
                          padding: AppSpacing.cardPadding,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 25,
                                    backgroundColor: AppColors.greenColor.withOpacity(0.1),
                                    backgroundImage: doctor.photoUrl != null ? NetworkImage(doctor.photoUrl!) : null,
                                    child: doctor.photoUrl == null
                                        ? const Icon(Icons.person, color: AppColors.greenColor)
                                        : null,
                                  ),
                                  AppSpacing.wMD,
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text("د. ${doctor.name}",
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold, fontSize: 16)),
                                        Text(doctor.specialization ?? '',
                                            style: TextStyle(color: AppColors.blueColor, fontSize: 12, fontWeight: FontWeight.w600)),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade50,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                        "${(((d['consultationFee'] ?? 0) as num).toDouble() > 0 ? ((d['consultationFee'] ?? 0) as num).toDouble() : (doctor.consultationPrice ?? 150.0)).toStringAsFixed(0)} ج",
                                        style: TextStyle(color: Colors.green.shade700, fontSize: 13, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                              AppSpacing.hMD,
                              const Divider(height: 1),
                              AppSpacing.hMD,
                              // عرض مواعيد العمل بناءً على الجدول العالمي
                              _DoctorScheduleSummary(doctorId: doctorId),
                              AppSpacing.hMD,
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.greenColor,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                                  ),
                                  onPressed: () => _openDoctor(
                                    context,
                                    doctor,
                                    assignmentId: doc.id,
                                  ),
                                  child: const Text("احجز الآن",
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  }).toList(),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ClinicServicesSection extends StatelessWidget {
  final String clinicId;
  const _ClinicServicesSection({required this.clinicId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('clinics').doc(clinicId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();
        final data = snapshot.data!.data() as Map<String, dynamic>?;
        if (data == null) return const SizedBox();

        final services = (data['services'] as List<dynamic>? ?? [])
            .map((e) => ClinicServiceModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();

        if (services.isEmpty) return const SizedBox();

        return Container(
          margin: const EdgeInsets.only(bottom: 24),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.teal.shade50.withOpacity(0.5),
            borderRadius: BorderRadius.circular(AppSizes.radiusLG),
            border: Border.all(color: Colors.teal.shade100),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.medical_information_outlined, color: Colors.teal.shade700, size: 20),
                  const SizedBox(width: 8),
                  Text("خدمات العيادة وأسعارها:",
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.teal.shade800)),
                ],
              ),
              const SizedBox(height: 12),
              ...services.map((s) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(s.name, style: TextStyle(color: Colors.grey.shade800, fontSize: 13)),
                        Text("${s.price.toStringAsFixed(0)} ج",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.teal)),
                      ],
                    ),
                  )),
            ],
          ),
        );
      },
    );
  }
}


class _DoctorScheduleSummary extends StatelessWidget {
  final String doctorId;
  const _DoctorScheduleSummary({required this.doctorId});

  String _formatTime(String t) {
    if (t.isEmpty) return '';
    try {
      final parts = t.split(':');
      var h = int.parse(parts[0]);
      final m = parts[1];
      final p = h >= 12 ? 'م' : 'ص';
      if (h > 12) h -= 12;
      if (h == 0) h = 12;
      return "$h:$m $p";
    } catch (_) { return t; }
  }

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
          return Row(
            children: [
              Icon(Icons.info_outline, size: 14, color: Colors.orange.shade300),
              const SizedBox(width: 6),
              const Text("لم يتم تحديد مواعيد عمل بعد", style: TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          );
        }

        final docs = snapshot.data!.docs;
        final workingDaysNames = docs
            .map((doc) => _dayAr[doc.id] ?? _dayAr[doc.id.toLowerCase()] ?? doc.id)
            .join('، ');

        final firstDay = docs.first.data() as Map<String, dynamic>;
        final start = firstDay['startTime'] ?? '';
        final end = firstDay['endTime'] ?? '';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.calendar_month_outlined, size: 14, color: Colors.teal),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    "أيام العمل: $workingDaysNames",
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.teal),
                  ),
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
                    "المواعيد: من ${_formatTime(start)} إلى ${_formatTime(end)}",
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

