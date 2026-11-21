// lib/Screens/organization/clinics_management_screen.dart
//
// تعرض عيادات فرع معين، وتوديك لدعوة دكتور لعيادة محددة.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/organization/add_clinic_screen.dart';
import 'package:shafy/Screens/organization/invite_doctor_screen.dart';
import 'package:shafy/features/organization/model/organization_model.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/organization/view_model/organization_state.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/dialog_utils.dart';

class ClinicsManagementScreen extends StatefulWidget {
  static const String route = "ClinicsManagementScreen";
  const ClinicsManagementScreen({super.key});

  @override
  State<ClinicsManagementScreen> createState() =>
      _ClinicsManagementScreenState();
}

class _ClinicsManagementScreenState extends State<ClinicsManagementScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'ClinicsManagementScreen',
      screenClass: 'ClinicsManagementScreen',
    );
  }

  late Map<String, dynamic> args;
  bool _didInit = false;

  String get _today => DateTime.now().toString().substring(0, 10);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInit) {
      args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
      context.read<OrganizationCubit>().getClinics(args['branchId']);
      _didInit = true;
    }
  }

  Widget _clinicStaffList(String clinicId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. الدكاترة المقبولين (Accepted) + الأسيستنت
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('doctorClinicAssignments')
              .where('clinicId', isEqualTo: clinicId)
              .where('status', isEqualTo: 'accepted')
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const SizedBox();
            }
            final docs = snapshot.data!.docs;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(height: 20),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text("الطاقم الطبي الحالي:",
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade700)),
                ),
                ...docs.map((doc) {
                  final d = doc.data() as Map<String, dynamic>;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.person, size: 14, color: AppColors.blueColor),
                            const SizedBox(width: 6),
                            Text("د. ${d['doctorName']}",
                                style: const TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w600)),
                          ],
                        ),
                        _assistantInfo(d['doctorId']),
                      ],
                    ),
                  );
                }),
              ],
            );
          },
        ),

        // 2. دعوات الدكاترة المعلقة (Pending)
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('organizationInvitations')
              .where('organizationId', isEqualTo: args['organizationId'])
              .where('clinicId', isEqualTo: clinicId)
              .where('status', isEqualTo: 'pending')
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const SizedBox();
            }
            final docs = snapshot.data!.docs;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                Text("دعوات بانتظار الرد:",
                    style: TextStyle(fontSize: 11, color: Colors.orange.shade700, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                ...docs.map((doc) {
                  final inv = doc.data() as Map<String, dynamic>;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.mail_outline, size: 12, color: Colors.orange),
                        const SizedBox(width: 6),
                        Text(inv['targetEmail'] ?? '',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                      ],
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ],
    );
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
          padding: const EdgeInsets.only(right: 20, top: 2),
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
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: AppColors.blueColor,
          iconTheme: const IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Text(args['branchName'] ?? 'العيادات', style: AppStyles.semi20white),
        ),
        body: BlocListener<OrganizationCubit, OrganizationState>(
          listener: (context, state) {
            if (state is OrganizationLoading) {
              DialogUtils.showLoading(context: context, message: "جاري التنفيذ...");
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
          child: BlocBuilder<OrganizationCubit, OrganizationState>(
            builder: (context, state) {
            if (state is OrganizationLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            final clinics = state is ClinicsLoaded ? state.clinics : <ClinicModel>[];

            return ListView(
              padding: AppSpacing.cardPadding,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () async {
                      await Navigator.pushNamed(
                        context,
                        AddClinicScreen.route,
                        arguments: {
                          'organizationId': args['organizationId'],
                          'branchId': args['branchId'],
                        },
                      );
                      if (context.mounted) {
                        context.read<OrganizationCubit>().getClinics(args['branchId']);
                      }
                    },
                    icon:  Icon(Icons.add, size: AppSizes.iconSM),
                    label: const Text("إضافة عيادة"),
                  ),
                ),
                if (clinics.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text("لا توجد عيادات في هذا الفرع بعد",
                          style: TextStyle(color: Colors.grey.shade500)),
                    ),
                  )
                else
                  ...clinics.map((clinic) => Container(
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
                            Icon(Icons.medical_services_outlined,
                                color: AppColors.blueColor),
                            AppSpacing.wMD,
                            Expanded(
                              child: Text(clinic.specialtyName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold, fontSize: 16)),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, color: AppColors.blueColor, size: 20),
                              tooltip: "تعديل العيادة",
                              onPressed: () async {
                                await Navigator.pushNamed(
                                  context,
                                  AddClinicScreen.route,
                                  arguments: {
                                    'organizationId': args['organizationId'],
                                    'branchId': args['branchId'],
                                    'clinic': clinic,
                                  },
                                );
                                if (context.mounted) {
                                  context.read<OrganizationCubit>().getClinics(args['branchId']);
                                }
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red, size: 22),
                              tooltip: "حذف العيادة بالكامل",
                              onPressed: () {
                                DialogUtils.showDeleteConfirm(
                                  context: context,
                                  message: "حذف عيادة \"${clinic.specialtyName}\" سيؤدي لإزالة جميع الدكاترة المنضمين لها. هل تريد الاستمرار؟",
                                  onConfirm: () {
                                    context.read<OrganizationCubit>().deleteClinic(clinic.id);
                                    context.read<OrganizationCubit>().getClinics(args['branchId']);
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                        _clinicStaffList(clinic.id),
                        if (clinic.services.isNotEmpty) ...[
                          AppSpacing.hSM,
                          ...clinic.services.map((s) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text("• ${s.name} — ${s.price.toStringAsFixed(0)} ج",
                                style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                          )),
                        ],
                        AppSpacing.hMD,
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pushNamed(
                                context,
                                InviteDoctorScreen.route,
                                arguments: {
                                  'organizationId': args['organizationId'],
                                  'organizationName': args['organizationName'] ?? '',
                                  'branchId': args['branchId'],
                                  'branchName': args['branchName'] ?? '',
                                  'clinicId': clinic.id,
                                  'clinicName': clinic.specialtyName,
                                },
                              );
                            },
                            icon: const Icon(Icons.person_add_outlined, size: 16),
                            label: const Text("دعوة دكتور لهذه العيادة"),
                          ),
                        ),
                      ],
                    ),
                  )),
              ],
            );
          },
        ),
      ),
    ));
  }
}
