// lib/Screens/doctor/visit_notes_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_text_styles.dart';
import 'package:shafy/widget/once_stream_builder.dart';

import '../../../utils/app_sizes.dart';

class VisitNotesScreen extends StatefulWidget {
  static const String route = "VisitNotesScreen";
  const VisitNotesScreen({super.key});

  @override
  State<VisitNotesScreen> createState() =>
      _VisitNotesScreenState();
}

class _VisitNotesScreenState extends State<VisitNotesScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'VisitNotesScreen',
      screenClass: 'VisitNotesScreen',
    );
  }

  String? patientId;
  String? patientName;
  bool _initialized = false;
  bool _sending = false;
  final _noteController = TextEditingController();
  final doctorId = FirebaseAuth.instance.currentUser!.uid;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)?.settings.arguments
          as Map?;
      patientId = args?['patientId'];
      patientName = args?['patientName'];
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Stream<QuerySnapshot> _notesStream() {
    return FirebaseFirestore.instance
        .collection('visit_notes')
        .where('doctorId', isEqualTo: doctorId)
        .where('patientId', isEqualTo: patientId)
        .orderBy('date', descending: true)
        .snapshots();
  }

  Future<void> _addNote() async {
    if (_noteController.text.trim().isEmpty || _sending) return;

    setState(() => _sending = true);
    final text = _noteController.text.trim();
    _noteController.clear();

    try {
      await FirebaseFirestore.instance
          .collection('visit_notes')
          .add({
        'doctorId': doctorId,
        'patientId': patientId,
        'patientName': patientName,
        'note': text,
        'date': Timestamp.now(),
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: AppColors.blueColor,
        iconTheme: IconThemeData(color: Colors.white),
        title: Column(
          children: [
            Text("ملاحظات الزيارات",
                style: AppTextStyles.h3White),
            Text(patientName ?? '',
                style: AppTextStyles.bodyMDWhite),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: OnceStreamBuilder<QuerySnapshot>(
              identity: '${doctorId}_${patientId}',
              createStream: _notesStream,
              builder: (_, snapshot) {
                if (snapshot.connectionState ==
                        ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                      child: CircularProgressIndicator());
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.notes_outlined,
                            size: AppSizes.iconXL,
                            color: Colors.grey.shade300),
                        AppSpacing.hMD,
                        Text("لا يوجد ملاحظات بعد",
                            style: AppTextStyles.bodyGrey),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: EdgeInsets.all(AppSizes.spaceLG),
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final note = docs[i].data()
                        as Map<String, dynamic>;
                    final date = (note['date'] as Timestamp)
                        .toDate();
                    return Container(
                      margin: EdgeInsets.only(
                          bottom: AppSizes.spaceMD),
                      padding: EdgeInsets.all(AppSizes.spaceLG),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(
                            AppSizes.radiusMD),
                        border: Border(
                            right: BorderSide(
                                color: AppColors.blueColor,
                                width: 4)),
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(note['note'] ?? '',
                              style: AppTextStyles.bodyMD),
                          AppSpacing.hSM,
                          Text(
                              "${date.day}/${date.month}/${date.year}",
                              style: AppTextStyles.bodySM),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // Add Note
          Container(
            padding: EdgeInsets.all(AppSizes.spaceLG),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _noteController,
                    maxLines: 2,
                    keyboardType: TextInputType.multiline,
                    decoration: InputDecoration(
                      hintText: "اكتب ملاحظة...",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                              AppSizes.radiusMD)),
                    ),
                  ),
                ),
                AppSpacing.wSM,
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.blueColor,
                    minimumSize: Size(
                        AppSizes.btnMD, AppSizes.btnMD),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                            AppSizes.radiusMD)),
                  ),
                  onPressed: _sending ? null : _addNote,
                  child: _sending
                      ? SizedBox(
                          width: AppSizes.iconSM,
                          height: AppSizes.iconSM,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(Icons.send, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
