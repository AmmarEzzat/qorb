// lib/Screens/doctor/visit_notes_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_text_styles.dart';

import '../../../utils/app_sizes.dart';

class VisitNotesScreen extends StatefulWidget {
  static const String route = "VisitNotesScreen";
  const VisitNotesScreen({super.key});

  @override
  State<VisitNotesScreen> createState() =>
      _VisitNotesScreenState();
}

class _VisitNotesScreenState extends State<VisitNotesScreen> {
  String? patientId;
  String? patientName;
  bool _initialized = false;
  final _noteController = TextEditingController();
  List<Map<String, dynamic>> _notes = [];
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
      _loadNotes();
    }
  }

  Future<void> _loadNotes() async {
    final result = await FirebaseFirestore.instance
        .collection('visit_notes')
        .where('doctorId', isEqualTo: doctorId)
        .where('patientId', isEqualTo: patientId)
        .orderBy('date', descending: true)
        .get();

    setState(() {
      _notes = result.docs.map((d) {
        final data = Map<String, dynamic>.from(d.data());
        data['id'] = d.id;
        return data;
      }).toList();
    });
  }

  Future<void> _addNote() async {
    if (_noteController.text.isEmpty) return;

    await FirebaseFirestore.instance
        .collection('visit_notes')
        .add({
      'doctorId': doctorId,
      'patientId': patientId,
      'patientName': patientName,
      'note': _noteController.text.trim(),
      'date': Timestamp.now(),
    });

    _noteController.clear();
    _loadNotes();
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
            child: _notes.isEmpty
                ? Center(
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
            )
                : ListView.builder(
              padding: EdgeInsets.all(AppSizes.spaceLG),
              itemCount: _notes.length,
              itemBuilder: (_, i) {
                final note = _notes[i];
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
                  onPressed: _addNote,
                  child: Icon(Icons.send,
                      color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}