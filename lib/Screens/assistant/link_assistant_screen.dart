// lib/Screens/assistant/link_assistant_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/assistant/view_model/assistant_cupit.dart';
import 'package:shafy/Screens/assistant/assistant_home_screen.dart';

import '../../features/view_model/auth_cubit.dart';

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

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: Colors.purple,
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
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // Icon Header
              Center(
                child: Column(
                  children: [
                    SizedBox(height: 16),
                    Container(
                      width: 80, height: 80,
                      decoration: BoxDecoration(
                        color: Colors.purple.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.support_agent_outlined,
                          color: Colors.purple, size: 40),
                    ),
                    SizedBox(height: 12),
                    Text("ربط حساب الأسيستنت",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        )),
                    SizedBox(height: 8),
                    Text(
                      "اختر الدعوة المرسلة إليك من الدكتور",
                      style: TextStyle(
                          color: Colors.grey, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 24),
                  ],
                ),
              ),

              // Pending Invitations
              if (pendingInvitations.isNotEmpty) ...[
                Text("الدعوات المنتظرة",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    )),
                SizedBox(height: 12),
                ...pendingInvitations.map((inv) =>
                    Container(
                      margin: EdgeInsets.only(bottom: 12),
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: Colors.purple.withOpacity(0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor:
                                Colors.purple.withOpacity(0.1),
                                child: Icon(
                                    Icons.medical_services_outlined,
                                    color: Colors.purple),
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        "د. ${inv['doctorName'] ?? ''}",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        )),
                                    Text(
                                        "دعوة للعمل كأسيستنت",
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 12,
                                        )),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          SizedBox(height: 12),

                          // Permissions Preview
                          Container(
                            padding: EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius:
                              BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text("الصلاحيات الممنوحة:",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: Colors.grey,
                                    )),
                                SizedBox(height: 6),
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

                          SizedBox(height: 12),

                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.purple,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                        BorderRadius.circular(10)),
                                  ),
                                  onPressed: () =>
                                      _acceptInvitation(inv['id']),
                                  child: Text("قبول الدعوة ✅",
                                      style: TextStyle(
                                          color: Colors.white)),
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
                      SizedBox(height: 40),
                      Icon(Icons.mail_outline,
                          size: 60, color: Colors.grey.shade300),
                      SizedBox(height: 16),
                      Text("لا توجد دعوات منتظرة",
                          style: TextStyle(color: Colors.grey)),
                      SizedBox(height: 8),
                      Text(
                        "اطلب من الدكتور إضافتك كأسيستنت\n"
                            "باستخدام إيميلك: "
                            "${FirebaseAuth.instance
                            .currentUser?.email ?? ''}",
                        style: TextStyle(
                            color: Colors.grey, fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 24),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.purple),
                        onPressed: _loadMyInvitations,
                        icon: Icon(Icons.refresh,
                            color: Colors.white),
                        label: Text("تحديث",
                            style: TextStyle(
                                color: Colors.white)),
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