import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/record_state.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';

class NotificationsScreen extends StatefulWidget {
  static const String route = "NotificationsScreen";

  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<RecordsCubit>().getPendingRecords();
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: AppColors.greenColor,
          iconTheme: IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Column(
            children: [
              Text("Notifications", style: AppStyles.semi20white),
              Text("الإشعارات", style: AppStyles.w800white),
            ],
          ),
        ),
        body: BlocBuilder<RecordsCubit, RecordsState>(
          builder: (context, state) {
            if (state is RecordsLoading) {
              return Center(child: CircularProgressIndicator());
            }
            if (state is RecordsSuccess) {
              if (state.records.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_none,
                          size: 60, color: Colors.grey),
                      SizedBox(height: 16),
                      Text("لا يوجد إشعارات",
                          style: AppStyles.w800grey),
                    ],
                  ),
                );
              }
              return ListView.builder(
                padding: EdgeInsets.all(16),
                itemCount: state.records.length,
                itemBuilder: (context, index) {
                  final record = state.records[index];
                  return Container(
                    margin: EdgeInsets.only(bottom: 12),
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: Colors.orange.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.description_outlined,
                                color: Colors.orange),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "وصفة طبية جديدة من Dr. ${record.doctorName}",
                                style: TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Text(
                          "التشخيص: ${record.diagnosis}",
                          style: TextStyle(
                              color: Colors.grey, fontSize: 13),
                        ),
                        SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.greenColor,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                onPressed: () {
                                  context.read<RecordsCubit>()
                                      .acceptRecord(record.id);
                                },
                                child: Text("قبول ✅",
                                    style: TextStyle(color: Colors.white)),
                              ),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: Colors.red),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                onPressed: () {
                                  context.read<RecordsCubit>()
                                      .rejectRecord(record.id);
                                },
                                child: Text("رفض ❌",
                                    style: TextStyle(color: Colors.red)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            }
            return SizedBox();
          },
        ),
      ),
    );
  }
}