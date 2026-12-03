// lib/Screens/HomeScreens/Doctor_Home/widget/doctor_clinics_section.dart
//
// بيظهر في الهوم بتاع الدكتور المستقل:
//  - لو معندوش عيادة: كارت يوجّهه يضيف أول عيادة (من غيرها المرضى مش بيقدروا يحجزوا).
//  - لو عنده: ملخص عياداته بالسعر والأيام.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shafy/Screens/clinics/manage_clinics_screen.dart';
import 'package:shafy/features/clinics/model/doctor_clinic_model.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/widget/once_stream_builder.dart';

class DoctorClinicsSection extends StatelessWidget {
  final String uid;
  const DoctorClinicsSection({super.key, required this.uid});

  void _openManage(BuildContext context) =>
      Navigator.pushNamed(context, ManageClinicsScreen.route);

  @override
  Widget build(BuildContext context) {
    return OnceStreamBuilder<QuerySnapshot>(
      identity: 'doctor_clinics_$uid',
      createStream: () => FirebaseFirestore.instance
          .collection('doctorClinics')
          .where('doctorId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'تعذر تحميل العيادات. تأكد إن قواعد doctorClinics منشورة.',
              style: TextStyle(color: Colors.red, fontSize: 12.5),
            ),
          );
        }
        if (!snap.hasData) return const SizedBox.shrink();

        final clinics = snap.data!.docs
            .map((d) => DoctorClinicModel.fromJson(
            d.data() as Map<String, dynamic>, d.id))
            .where((c) => c.isActive)
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));

        return Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: clinics.isEmpty
                ? Border.all(color: Colors.orange.shade300, width: 1.5)
                : null,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: clinics.isEmpty
              ? _emptyState(context)
              : _clinicsList(context, clinics),
        );
      },
    );
  }

  Widget _emptyState(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.add_business_outlined,
                  color: Colors.orange.shade700, size: 22),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'ضيف عيادتك عشان المرضى يحجزوا عندك',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'من غير عيادة (سعر الكشف ومواعيد الشغل) مش هيظهر لك مواعيد متاحة للحجز.',
          style: TextStyle(
              color: Colors.grey.shade700, fontSize: 12.5, height: 1.4),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _openManage(context),
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text('إضافة عيادة',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.greenColor,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _clinicsList(BuildContext context, List<DoctorClinicModel> clinics) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.local_hospital_outlined,
                color: AppColors.blueColor, size: 20),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('عياداتي',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
            ),
            TextButton(
              onPressed: () => _openManage(context),
              child: const Text('إدارة'),
            ),
          ],
        ),
        for (final c in clinics.take(3)) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14)),
                    Text(
                      [
                        if (c.shortLocation.isNotEmpty) c.shortLocation,
                        '${c.workingDays.length} أيام في الأسبوع',
                      ].join(' · '),
                      style: TextStyle(
                          color: Colors.grey.shade600, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Text('${c.consultationFee.toStringAsFixed(0)} جنيه',
                  style: TextStyle(
                      color: AppColors.greenColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5)),
            ],
          ),
        ],
        if (clinics.length > 3)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('+ ${clinics.length - 3} عيادات أخرى',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
          ),
      ],
    );
  }
}