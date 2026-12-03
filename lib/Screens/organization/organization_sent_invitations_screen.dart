// lib/Screens/organization/organization_sent_invitations_screen.dart
//
// اتحولت بالكامل لـ StreamBuilder مستقل بعيد عن OrganizationCubit
// المشترك — عشان (أ) تبقى لحظية فعليًا، و(ب) متتأثرش لو شاشة تانية
// (زي الهوم) لسه بتجيب فروع/إحصائية في الخلفية وبتغيّر state الكيوبت
// المشترك وهي مفتوحة.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/auth_state.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';

class OrganizationSentInvitationsScreen extends StatefulWidget {
  static const String route = "OrganizationSentInvitationsScreen";
  const OrganizationSentInvitationsScreen({super.key});

  @override
  State<OrganizationSentInvitationsScreen> createState() => _OrganizationSentInvitationsScreenState();
}

class _OrganizationSentInvitationsScreenState extends State<OrganizationSentInvitationsScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'OrganizationSentInvitationsScreen',
      screenClass: 'OrganizationSentInvitationsScreen',
    );
  }

  Widget _statusChip(String status) {
    Color color;
    String label;
    switch (status) {
      case 'accepted':
        color = Colors.green;
        label = "مقبولة ✅";
        break;
      case 'declined':
        color = Colors.red;
        label = "مرفوضة ❌";
        break;
      default:
        color = Colors.orange;
        label = "معلّقة ⏳";
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 12)),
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
              title: Text("الدعوات المرسلة", style: AppStyles.semi20white),
            ),
            body: orgId == null
                ? const Center(child: Text("لا توجد مؤسسة مرتبطة بهذا الحساب"))
                : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('organizationInvitations')
                  .where('organizationId', isEqualTo: orgId)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                      child: Text("خطأ في تحميل الدعوات: ${snapshot.error}",
                          style: const TextStyle(color: Colors.red)));
                }

                final docs = (snapshot.data?.docs ?? [])
                    .where((d) => (d.data() as Map<String, dynamic>)['status'] != 'terminated')
                    .toList();
                
                if (docs.isEmpty) {
                  return Center(
                    child: Text("لم يتم إرسال أي دعوات بعد",
                        style: TextStyle(color: Colors.grey.shade500)),
                  );
                }

                return ListView(
                  padding: AppSpacing.cardPadding,
                  children: docs.map((d) {
                    final inv = d.data() as Map<String, dynamic>;
                    final invId = d.id;
                    final status = inv['status'] ?? 'pending';
                    final isPending = status == 'pending';

                    return Container(
                      margin: AppSpacing.cardMarginBottom,
                      padding: AppSpacing.cardPadding,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(inv['targetEmail'] ?? '',
                                    style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text("${inv['branchName'] ?? ''} — ${inv['clinicName'] ?? ''}",
                                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                              ],
                            ),
                          ),
                          _statusChip(status),
                          const SizedBox(width: 8),
                          IconButton(
                            constraints: const BoxConstraints(),
                            padding: EdgeInsets.zero,
                            icon: Icon(
                                isPending ? Icons.cancel_outlined : Icons.delete_outline,
                                color: Colors.red,
                                size: 20),
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: Text(isPending ? "سحب الدعوة" : "مسح من القائمة"),
                                  content: Text(isPending
                                      ? "هل أنت متأكد من سحب هذه الدعوة؟ سيتمكن الطبيب من تلقي دعوة جديدة لاحقاً."
                                      : "هل تريد مسح هذا السجل من القائمة؟ لن يؤثر هذا على عمل الطبيب إذا كان قد قبل الدعوة بالفعل."),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("إلغاء")),
                                    TextButton(
                                      onPressed: () {
                                        context.read<OrganizationCubit>().cancelInvitation(invId);
                                        Navigator.pop(ctx);
                                      },
                                      child: Text(isPending ? "سحب" : "مسح",
                                          style: const TextStyle(color: Colors.red)),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
