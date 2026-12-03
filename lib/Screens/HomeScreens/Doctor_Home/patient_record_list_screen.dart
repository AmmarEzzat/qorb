
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/medical_record_details/medical_record_details_screen.dart';
import 'package:shafy/features/view_model/record_state.dart';

import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/widget/patient_card.dart';


class PatientRecordsListScreen extends StatefulWidget {
  static String route = "PatientRecordsListScreen";
  const PatientRecordsListScreen({super.key});

  @override
  State<PatientRecordsListScreen> createState() =>
      _PatientRecordsListScreenState();
}

class _PatientRecordsListScreenState extends State<PatientRecordsListScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'PatientRecordsListScreen',
      screenClass: 'PatientRecordsListScreen',
    );

    context.read<RecordsCubit>().getDoctorRecords();
  }

  String getTimeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hours ago';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return '${diff.inDays ~/ 7} weeks ago';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("كل الروشتات"),
        centerTitle: true,
      ),
      body: BlocBuilder<RecordsCubit, RecordsState>(
        builder: (context, recordState) {
          if (recordState is RecordsLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (recordState is RecordsSuccess) {
            if (recordState.records.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.medical_services_outlined,
                        size: 60, color: Colors.grey),
                    AppSpacing.hLG,
                    const Text("لا يوجد مرضى", style: TextStyle(color: Colors.grey)),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: recordState.records.length,
              itemBuilder: (context, index) {
                final record = recordState.records[index];
                return Dismissible(
                  key: Key(record.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: EdgeInsets.only(right: AppSizes.spaceXL),
                    margin: AppSpacing.cardMarginBottom,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.delete, color: Colors.white, size: AppSizes.iconLG),
                        Text("حذف", style: TextStyle(color: Colors.white, fontSize: AppSizes.sm)),
                      ],
                    ),
                  ),
                  confirmDismiss: (direction) async {
                    bool confirm = false;
                    await showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Row(
                          children: [
                            const Icon(Icons.warning_amber, color: Colors.red),
                            AppSpacing.wSM,
                            const Text("تأكيد الحذف"),
                          ],
                        ),
                        content: Text(
                            "هل تريد حذف روشتة ${record.patientName}؟\nلن تتمكن من استعادتها."),
                        actions: [
                          TextButton(
                            onPressed: () {
                              confirm = false;
                              Navigator.pop(context);
                            },
                            child: const Text("إلغاء", style: TextStyle(color: Colors.grey)),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                            onPressed: () {
                              confirm = true;
                              Navigator.pop(context);
                            },
                            child: const Text("حذف", style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    );
                    return confirm;
                  },
                  onDismissed: (direction) {
                    context.read<RecordsCubit>().deleteRecord(record.id);
                  },
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        MedicalRecordDetailsScreen.route,
                        arguments: record,
                      );
                    },
                    child: PatientCard(
                      name: record.patientName,
                      nameAr: record.patientName,
                      username: record.patientId,
                      timeAgo: getTimeAgo(record.date),
                    ),
                  ),
                );
              },
            );
          }

          return const Center(child: Text("لا يوجد مرضى"));
        },
      ),
    );
  }
}