// lib/Screens/prescriptions/prescriptions_screen.dart

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/view_model/record_state.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import '../../utils/Colors.dart';
import '../../utils/app_Styles.dart';
import '../../utils/dialog_utils.dart';
import '../../widget/prescription_card.dart';
import '../HomeScreens/Patient_Home/medical_record_details/medical_record_details_screen.dart';

class PrescriptionsScreen extends StatefulWidget {
  static const String route = "PrescriptionsScreen";
  const PrescriptionsScreen({super.key});

  @override
  State<PrescriptionsScreen> createState() =>
      _PrescriptionsScreenState();
}

class _PrescriptionsScreenState extends State<PrescriptionsScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'PrescriptionsScreen',
      screenClass: 'PrescriptionsScreen',
    );
    context.read<RecordsCubit>().getPatientRecords();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: AppColors.greenColor,
          iconTheme: IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Column(
            children: [
              Text("Prescriptions", style: AppStyles.semi20white),
              Text("روشتاتي", style: AppStyles.w800white),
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
                      Icon(Icons.description_outlined,
                          size: 80, color: Colors.grey.shade300),
                      AppSpacing.hLG,
                      Text("لا يوجد روشتات",
                          style: TextStyle(color: Colors.grey, fontSize: AppSizes.lg)),
                    ],
                  ),
                );
              }
              return ListView.builder(
                padding: AppSpacing.cardPadding,
                itemCount: state.records.length,
                itemBuilder: (_, i) {
                  final record = state.records[i];
                  return PrescriptionCard(
                    record: record,
                    onTap: () => Navigator.pushNamed(
                        context,
                        MedicalRecordDetailsScreen.route,
                        arguments: record),
                    onDelete: () {
                      DialogUtils.showDeleteConfirm(
                        context: context,
                        message: "هل تريد حذف هذه الروشتة؟",
                        onConfirm: () => context
                            .read<RecordsCubit>()
                            .deletePatientRecord(record.id),
                      );
                    },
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