// lib/Screens/assistant/link_assistant_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/assistant/view_model/assistant_cupit.dart';
import 'package:shafy/Screens/assistant/assistant_home_screen.dart';

import '../../features/view_model/auth_cubit.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';

import '../../utils/app_Styles.dart';
import '../../utils/dialog_utils.dart';

class LinkAssistantScreen extends StatefulWidget {
  static const String route = "LinkAssistantScreen";
  const LinkAssistantScreen({super.key});

  @override
  State<LinkAssistantScreen> createState() =>
      _LinkAssistantScreenState();
}

class _LinkAssistantScreenState extends State<LinkAssistantScreen> {
  final doctorEmailController = TextEditingController();
  List<Map<String, dynamic>> pendingInvitations = [];
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'LinkAssistantScreen',
      screenClass: 'LinkAssistantScreen',
    );
    _loadMyInvitations();
  }

  @override
  void dispose() {
    doctorEmailController.dispose();
    super.dispose();
  }

  // جيب الدعوات المنتظرة للأسيستنت ده
  Future<void> _loadMyInvitations() async {
    setState(() => isLoading = true);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final userDoc = await FirebaseFirestore.instance
          .collection('users').doc(uid).get();
      final email = userDoc.data()?['email'] ?? '';

      final result = await FirebaseFirestore.instance
          .collection('invitations')
          .where('assistantEmail', isEqualTo: email)
          .where('status', isEqualTo: 'pending')
          .get();

      setState(() {
        pendingInvitations = result.docs.map((d) {
          final data = Map<String, dynamic>.from(d.data());
          data['id'] = d.id;
          return data;
        }).toList();
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> _acceptInvitation(String invitationId) async {
    DialogUtils.showLoading(
      context: context,
      message: "جاري الربط...",
    );
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      await context.read<AssistantCubit>().acceptInvitation(
        invitationId: invitationId,
        assistantUid: uid,
      );
      DialogUtils.hideLoading(context);

      if (context.mounted) {
        // ← روح للـ AssistantHomeScreen مباشرة
        Navigator.pushNamedAndRemoveUntil(
            context,
            AssistantHomeScreen.route,
                (r) => false);
      }
    } catch (e) {
      DialogUtils.hideLoading(context);
    }
  }

  Future<void> _declineInvitation(String invitationId) async {
    try {
      await context.read<AssistantCubit>().declineAssistantInvitation(invitationId);
      await _loadMyInvitations(); // تحديث القائمة
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("تم رفض الدعوة"), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      debugPrint("Error declining invite: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: Colors.teal,
          iconTheme: IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Column(
            children: [
              Text("Link Account", style: AppStyles.semi20white),
              Text("ربط الحساب بالدكتور", style: AppStyles.w800white),
            ],
          ),
        ),
        body: isLoading
            ? Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // Icon Header
              Center(
                child: Column(
                  children: [
                    AppSpacing.hLG,
                    Container(
                      width: 80, height: 80,
                      decoration: BoxDecoration(
                        color: Colors.teal.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.support_agent_outlined,
                          color: Colors.teal, size: AppSizes.iconXL),
                    ),
                    AppSpacing.hMD,
                    Text("ربط حساب الأسيستنت",
                        style: TextStyle(
                          fontSize: AppSizes.xl,
                          fontWeight: FontWeight.bold,
                        )),
                    AppSpacing.hSM,
                    Text(
                      "اختر الدعوة المرسلة إليك من الدكتور",
                      style: TextStyle(
                          color: Colors.grey, fontSize: AppSizes.md),
                      textAlign: TextAlign.center,
                    ),
                    AppSpacing.hXX,
                  ],
                ),
              ),

              // Pending Invitations
              if (pendingInvitations.isNotEmpty) ...[
                Text("الدعوات المنتظرة",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: AppSizes.lg,
                    )),
                AppSpacing.hMD,
                ...pendingInvitations.map((inv) =>
                    Container(
                      margin: AppSpacing.cardMarginBottom,
                      padding: AppSpacing.cardPadding,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                        border: Border.all(
                            color: Colors.teal.withOpacity(0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor:
                                Colors.teal.withOpacity(0.1),
                                child: Icon(
                                    Icons.medical_services_outlined,
                                    color: Colors.teal, size: AppSizes.iconMD),
                              ),
                              AppSpacing.wMD,
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        "د. ${inv['doctorName'] ?? ''}",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: AppSizes.lg,
                                        )),
                                    Text(
                                        "دعوة للعمل كأسيستنت",
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: AppSizes.sm,
                                        )),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          AppSpacing.hMD,

                          // Permissions Preview
                          Container(
                            padding: EdgeInsets.all(AppSizes.spaceMD),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius:
                              BorderRadius.circular(AppSizes.radiusSM),
                            ),
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text("الصلاحيات الممنوحة:",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: AppSizes.sm,
                                      color: Colors.grey,
                                    )),
                                AppSpacing.hXS,
                                _permChip(
                                    "عرض المواعيد",
                                    inv['permissions']
                                    ['viewAppointments'] ?? false),
                                _permChip(
                                    "إدارة المواعيد",
                                    inv['permissions']
                                    ['manageAppointments'] ?? false),
                                _permChip(
                                    "إدارة قائمة الانتظار",
                                    inv['permissions']
                                    ['manageWaitingList'] ?? false),
                              ],
                            ),
                          ),

                          AppSpacing.hMD,

                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(color: Colors.red),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                        BorderRadius.circular(AppSizes.radiusMD)),
                                  ),
                                  onPressed: () {
                                    DialogUtils.showDeleteConfirm(
                                      context: context,
                                      message: "هل أنت متأكد من رفض هذه الدعوة؟",
                                      onConfirm: () => _declineInvitation(inv['id']),
                                    );
                                  },
                                  child: Text("رفض الدعوة ❌",
                                      style: TextStyle(
                                          color: Colors.red, fontSize: AppSizes.md)),
                                ),
                              ),
                              AppSpacing.wMD,
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.teal,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                        BorderRadius.circular(AppSizes.radiusMD)),
                                  ),
                                  onPressed: () =>
                                      _acceptInvitation(inv['id']),
                                  child: Text("قبول الدعوة ✅",
                                      style: TextStyle(
                                          color: Colors.white, fontSize: AppSizes.md)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )).toList(),
              ]
              else
                Center(
                  child: Column(
                    children: [
                      SizedBox(height: AppSizes.avatarLG),
                      Icon(Icons.mail_outline,
                          size: 60, color: Colors.grey.shade300),
                      AppSpacing.hLG,
                      Text("لا توجد دعوات منتظرة",
                          style: TextStyle(color: Colors.grey)),
                      AppSpacing.hSM,
                      Text(
                        "اطلب من الدكتور إضافتك كأسيستنت\n"
                            "باستخدام إيميلك: "
                            "${FirebaseAuth.instance
                            .currentUser?.email ?? ''}",
                        style: TextStyle(
                            color: Colors.grey, fontSize: AppSizes.sm),
                        textAlign: TextAlign.center,
                      ),
                      AppSpacing.hXX,
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal),
                        onPressed: _loadMyInvitations,
                        icon: Icon(Icons.refresh,
                            color: Colors.white, size: AppSizes.iconSM),
                        label: Text("تحديث",
                            style: TextStyle(
                                color: Colors.white, fontSize: AppSizes.md)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _permChip(String label, bool value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(
            value ? Icons.check_circle : Icons.cancel,
            size: 14,
            color: value ? Colors.green : Colors.red,
          ),
          SizedBox(width: 6),
          Text(label,
              style: TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}