import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/record_state.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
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
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'NotificationsScreen',
      screenClass: 'NotificationsScreen',
    );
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
                      AppSpacing.hLG,
                      Text("لا يوجد إشعارات",
                          style: AppStyles.w800grey),
                    ],
                  ),
                );
              }
              return ListView.builder(
                padding: AppSpacing.cardPadding,
                itemCount: state.records.length,
                itemBuilder: (context, index) {
                  final record = state.records[index];
                  return  Container(
                    margin: AppSpacing.cardMarginBottom,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Column(
                      children: [
                        // ← لو لفرد الأسرة بين دي
                        if (record.isFamilyMember)
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                                horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceXS),
                            decoration: BoxDecoration(
                              color: Colors.purple.shade50,
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(AppSizes.radiusMD),
                                topRight: Radius.circular(AppSizes.radiusMD),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.family_restroom,
                                    size: AppSizes.iconSM, color: Colors.purple),
                                AppSpacing.wXS,
                                Text(
                                    "هذه الوصفة لـ: ${record.patientName}",
                                    style: TextStyle(
                                      color: Colors.purple,
                                      fontSize: AppSizes.sm,
                                      fontWeight: FontWeight.bold,
                                    )),
                              ],
                            ),
                          ),

                        Padding(
                          padding: AppSpacing.cardPadding,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.description_outlined,
                                      color: Colors.orange, size: AppSizes.iconMD),
                                  AppSpacing.wSM,
                                  Expanded(
                                    child: Text(
                                        "وصفة طبية جديدة من Dr. ${record.doctorName}",
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold, fontSize: AppSizes.md)),
                                  ),
                                ],
                              ),
                              AppSpacing.hSM,
                              Text(
                                  "التشخيص: ${record.diagnosis}",
                                  style: TextStyle(
                                      color: Colors.grey, fontSize: AppSizes.md)),
                              AppSpacing.hMD,
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.greenColor,
                                        shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
                                      ),
                                      onPressed: () {
                                        context.read<RecordsCubit>()
                                            .acceptRecord(record.id);
                                      },
                                      child: Text("قبول ✅",
                                          style: TextStyle(color: Colors.white, fontSize: AppSizes.md)),
                                    ),
                                  ),
                                  AppSpacing.wSM,
                                  Expanded(
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        side: BorderSide(color: Colors.red),
                                        shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
                                      ),
                                      onPressed: () {
                                        context.read<RecordsCubit>()
                                            .rejectRecord(record.id);
                                      },
                                      child: Text("رفض ❌",
                                          style: TextStyle(color: Colors.red, fontSize: AppSizes.md)),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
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