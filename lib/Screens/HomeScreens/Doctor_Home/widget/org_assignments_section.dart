// lib/Screens/HomeScreens/Doctor_Home/widget/org_assignments_section.dart
//
// دكتور المؤسسة بيشوف هنا عياداته وشروطه (سعر الكشف وأيام ومواعيد الشغل).
// للعرض بس: المؤسسة هي اللي بتحددها وبتعدّلها.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:shafy/features/organization/model/organization_model.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/appoinment_format.dart';

import 'package:shafy/widget/once_stream_builder.dart';

import '../../../organization/widget/assignment_terms_form.dart' show kWeekDays;

class OrgAssignmentsSection extends StatelessWidget {
  final String uid;
  const OrgAssignmentsSection({super.key, required this.uid});

  String _daysLabel(List<String> codes) {
    final names = {for (final d in kWeekDays) d.key: d.value};
    final list = kWeekDays
        .where((d) => codes.contains(d.key))
        .map((d) => names[d.key]!)
        .toList();
    return list.isEmpty ? 'لم تُحدد أيام' : list.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return OnceStreamBuilder<QuerySnapshot>(
      identity: 'org_assignments_$uid',
      createStream: () => FirebaseFirestore.instance
          .collection('doctorClinicAssignments')
          .where('doctorId', isEqualTo: uid)
          .where('status', isEqualTo: 'accepted')
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.shrink();
        final items = snap.data!.docs
            .map((d) => DoctorClinicAssignmentModel.fromJson(
            d.data() as Map<String, dynamic>, d.id))
            .toList();
        if (items.isEmpty) return const SizedBox.shrink();

        return Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.apartment_outlined,
                      color: AppColors.blueColor, size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('عياداتي في المؤسسة',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 15.5)),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text('المؤسسة هي اللي بتحدد السعر والمواعيد دي.',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
              for (final a in items) ...[
                const Divider(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: Text('${a.branchName} — ${a.clinicName}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14)),
                    ),
                    Text(
                      a.consultationFee > 0
                          ? '${a.consultationFee.toStringAsFixed(0)} جنيه'
                          : 'السعر لم يُحدد',
                      style: TextStyle(
                        color: a.consultationFee > 0
                            ? AppColors.greenColor
                            : Colors.grey,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(_daysLabel(a.workingDays),
                    style:
                    TextStyle(color: Colors.grey.shade700, fontSize: 12.5)),
                if (a.startTime.isNotEmpty && a.endTime.isNotEmpty)
                  Text(
                      'من ${formatTimeAr(a.startTime)} إلى ${formatTimeAr(a.endTime)}'
                          ' • كشف كل ${a.appointmentDuration} دقيقة',
                      style: TextStyle(
                          color: Colors.grey.shade600, fontSize: 12)),
              ],
            ],
          ),
        );
      },
    );
  }
}