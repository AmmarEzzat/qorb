import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_details_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_list_screen.dart';
import 'package:shafy/Screens/book_appointment_screen.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/widget/rating_widget.dart';

class DoctorCard extends StatelessWidget {
  final int index;
  final UserModel doctor;
  final bool selectMode;
  final Function(UserModel)? onSelect;

  const DoctorCard({
    required this.doctor,
    required this.index,
    this.selectMode = false,
    this.onSelect,
  });

  // كاش للـ Futures الخاصة بالمؤسسات لمنع إعادة الاستعلامات أثناء التمرير (Scroll)
  static final Map<String, Future<QuerySnapshot>> _assignmentFutures = {};

  Future<QuerySnapshot> _getAssignmentFuture(String doctorUid) {
    return _assignmentFutures.putIfAbsent(
      doctorUid,
      () => FirebaseFirestore.instance
          .collection('doctorClinicAssignments')
          .where('doctorId', isEqualTo: doctorUid)
          .where('status', isEqualTo: 'accepted')
          .limit(2)
          .get(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: AppSpacing.cardMarginBottom,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
        boxShadow: [
          BoxShadow(
            color: AppColors.greenColor.withOpacity(0.1),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: AppSpacing.cardPadding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: AppColors.blueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                  ),
                  child: doctor.photoUrl != null
                      ? ClipRRect(
                    borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                    child: Image.network(
                      doctor.photoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Icon(Icons.medical_services_outlined,
                              color: AppColors.blueColor, size: AppSizes.iconXL),
                    ),
                  )
                      : Icon(Icons.medical_services_outlined,
                      color: AppColors.blueColor, size: 45),
                ),

                AppSpacing.wLG,

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                                "D. ${doctor.name ?? ''}",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: AppSizes.lg,
                                )),
                          ),
                          if (doctor.isVerified == true)
                            Row(
                              children: [
                                Icon(Icons.verified,
                                    color: Colors.green, size: AppSizes.sm),
                                AppSpacing.wXS,
                                Text("موثق",
                                    style: TextStyle(
                                      color: Colors.green,
                                      fontSize: AppSizes.xs,
                                    )),
                              ],
                            ),
                        ],
                      ),
                      SizedBox(height: AppSizes.h(1)),
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: AppSizes.spaceSM, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.blueColor.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                            ),
                            child: Text(
                                doctor.specialization ?? '',
                                style: TextStyle(
                                  color: AppColors.blueColor,
                                  fontSize: AppSizes.xs,
                                  fontWeight: FontWeight.w600,
                                )),
                          ),
                          // بادچ المرفق بالمؤسسة الطبية (فقط لو الدكتور ينتمي لمؤسسة)
                          if (doctor.organizationId != null) ...[
                            const SizedBox(width: 6),
                            FutureBuilder<QuerySnapshot>(
                              future: _getAssignmentFuture(doctor.uid),
                              builder: (context, snap) {
                                final docs = snap.data?.docs ?? [];
                                if (docs.isEmpty) return const SizedBox();

                                final first = docs.first.data() as Map<String, dynamic>;
                                final label = docs.length > 1
                                    ? "${first['branchName'] ?? ''} +${docs.length - 1}"
                                    : "${first['branchName'] ?? ''} — ${first['clinicName'] ?? ''}";

                                return Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.indigo.withOpacity(0.08),
                                      borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.local_hospital_outlined,
                                            size: 10, color: Colors.indigo),
                                        const SizedBox(width: 3),
                                        Flexible(
                                          child: Text(label,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  color: Colors.indigo,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600)),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                      if (doctor.summary?.isNotEmpty == true) ...[
                        SizedBox(height: AppSizes.h(1)),
                        Text(
                            doctor.summary!.length > 60
                                ? '${doctor.summary!.substring(0, 60)}...'
                                : doctor.summary!,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: AppSizes.xs,
                              height: 1.4,
                            )),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          Divider(height: 1, color: Colors.grey.shade100),
          Padding(
            padding: AppSpacing.cardPadding,
            child: RatingWidget(
              doctorId: doctor.uid,
              initialRating: doctor.rating,
              initialCount: doctor.ratingCount,
              interactive: false,
            ),
          ),
          Divider(height: 1, color: Colors.grey.shade100),
          Padding(
            padding: EdgeInsets.symmetric(
                horizontal: AppSizes.spaceLG, vertical: AppSizes.spaceMD),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.badge_outlined,
                        size: AppSizes.sm, color: Colors.grey),
                    SizedBox(width: AppSizes.w(1)),
                    Text(
                        doctor.licenseNumber?.isNotEmpty == true
                            ? "نقابة: ${doctor.licenseNumber}"
                            : "طبيب مسجل",
                        style: TextStyle(
                            color: Colors.grey, fontSize: AppSizes.xs)),
                  ],
                ),
                if (!selectMode)
                  FloatingActionButton.extended(
                    heroTag: "doctor_$index",
                    backgroundColor: AppColors.greenColor,
                    onPressed: () async {
                      await Navigator.pushNamed(
                        context,
                        DoctorDetailsScreen.route,
                        arguments: doctor,
                      );
                      if (context.mounted) {
                        context.read<AppointmentCubit>().getPatientAppointments();
                      }
                    },
                    icon: Icon(Icons.add, color: Colors.white, size: AppSizes.iconSM),
                    label: Text(
                      "حجز موعد جديد",
                      style: TextStyle(color: Colors.white, fontSize: AppSizes.md),
                    ),
                  )
                else
                  ElevatedButton(
                    onPressed: () => onSelect?.call(doctor),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.blueColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                      ),
                    ),
                    child: Text("اختيار", style: TextStyle(color: Colors.white)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}