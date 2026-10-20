// lib/Screens/organization/organization_appointments_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/auth_state.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';

class OrganizationAppointmentsScreen extends StatefulWidget {
  static const String route = "OrganizationAppointmentsScreen";
  const OrganizationAppointmentsScreen({super.key});

  @override
  State<OrganizationAppointmentsScreen> createState() => _OrganizationAppointmentsScreenState();
}

class _OrganizationAppointmentsScreenState extends State<OrganizationAppointmentsScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'OrganizationAppointmentsScreen',
      screenClass: 'OrganizationAppointmentsScreen',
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
              title:   Text("كل مواعيد المؤسسة", style: AppStyles.semi20white),
            ),
            body: orgId == null
                ? const Center(child: Text("لا توجد مؤسسة مرتبطة"))
                : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('appointments')
                  .where('organizationId', isEqualTo: orgId)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text("خطأ: ${snapshot.error}"));
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.event_busy_outlined, size: 80, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        Text("لا توجد حجوزات للمؤسسة بعد",
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 40),
                          child: Text(
                            "عندما يقوم المرضى بالحجز في عيادات فروعك، ستظهر جميع تفاصيل المواعيد هنا.",
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                var appointments = docs
                    .map((d) => AppointmentModel.fromJson(
                    d.data() as Map<String, dynamic>, d.id))
                    .where((a) => !a.hiddenFromOrg) // ← فلترة المواعيد المخفية عن المؤسسة
                    .toList();

                // ترتيب محلي حسب التاريخ والوقت لضمان العمل بدون index معقد
                appointments.sort((a, b) {
                  final dateCompare = b.date.compareTo(a.date);
                  if (dateCompare != 0) return dateCompare;
                  return b.time.compareTo(a.time);
                });

                return ListView.builder(
                  padding: AppSpacing.cardPadding,
                  itemCount: appointments.length,
                  itemBuilder: (context, i) {
                    final apt = appointments[i];
                    return Container(
                      margin: AppSpacing.cardMarginBottom,
                      padding: AppSpacing.cardPadding,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: AppColors.blueColor.withOpacity(0.1),
                                child: const Icon(Icons.person_outline,
                                    color: AppColors.blueColor),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(apt.patientName,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold, fontSize: 16)),
                                    Text("مع د. ${apt.doctorName}",
                                        style: TextStyle(
                                            color: Colors.grey.shade600, fontSize: 13)),
                                    if (apt.branchName != null)
                                      Text("${apt.branchName} — ${apt.clinicName}",
                                          style: TextStyle(
                                              color: AppColors.blueColor.withOpacity(0.7), fontSize: 12, fontWeight: FontWeight.w500)),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: apt.statusColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  apt.statusAr,
                                  style: TextStyle(
                                      color: apt.statusColor,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                constraints: const BoxConstraints(),
                                padding: EdgeInsets.zero,
                                icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                                onPressed: () {
                                  showDialog(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text("مسح الموعد"),
                                      content: const Text("هل أنت متأكد من مسح هذا الموعد من قائمتك؟ لن يتم مسحه من عند المريض أو المساعد."),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("إلغاء")),
                                        TextButton(
                                          onPressed: () {
                                            context.read<AppointmentCubit>().hideAppointmentFromOrganization(apt.id);
                                            Navigator.pop(ctx);
                                          },
                                          child: const Text("مسح", style: TextStyle(color: Colors.red)),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.event, size: 14, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(apt.date,
                                      style: const TextStyle(fontSize: 13, color: Colors.grey)),
                                  const SizedBox(width: 12),
                                  const Icon(Icons.access_time, size: 14, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(apt.time,
                                      style: const TextStyle(fontSize: 13, color: Colors.grey)),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }
}
