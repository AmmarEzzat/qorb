import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_profile/doctor_drawer.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/medical_record_details/medical_record_details_screen.dart';
import 'package:shafy/Screens/notification/notification_screen.dart';
import 'package:shafy/features/view_model/record_state.dart';
import 'package:shafy/utils/dialog_utils.dart';
import '../../../features/view_model/auth_cubit.dart';
import '../../../features/view_model/auth_state.dart';
import '../../../utils/Colors.dart';
import '../../../utils/app_Styles.dart';
import '../../../widget/patient_card.dart';
import '../../../widget/stat_card.dart';
import 'search_patient_screen.dart';

class DoctorHomeScreen extends StatefulWidget {
  static String route = "DoctorHomeScreen";
  const DoctorHomeScreen({super.key});

  @override
  State<DoctorHomeScreen> createState() => _DoctorHomeScreenState();
}

class _DoctorHomeScreenState extends State<DoctorHomeScreen> {
  @override
  void initState() {
    super.initState();
    context.read<AuthCubit>().getCurrentUser();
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
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        final user = context.read<AuthCubit>().currentUser;

        return SafeArea(
          child: Scaffold(
            drawer: DoctorDrawer(),
            resizeToAvoidBottomInset: false,
            backgroundColor: Colors.grey.shade100,
            body: Column(
              children: [
                // Header
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.only(
                    bottom: height * 0.002,
                    left: width * 0.03,
                    right: width * 0.03,
                    top: height * 0.02,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.blueColor,
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(30),
                      bottomRight: Radius.circular(30),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Builder(
                            builder: (context) => InkWell(
                              onTap: () => Scaffold.of(context).openDrawer(),
                              child: Icon(Icons.menu,
                                  color: Colors.white, size: 30),
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: height * 0.024),

                      Center(
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 45,
                              backgroundColor: Colors.white,
                              backgroundImage: user?.photoUrl != null
                                  ? NetworkImage(user!.photoUrl!) as ImageProvider
                                  : null,
                              child: user?.photoUrl == null
                                  ? Icon(Icons.medical_services_outlined,
                                  color: AppColors.blueColor, size: 40)
                                  : null,
                            ),
                            SizedBox(height: height * 0.015),
                            Text(
                              "Dr. ${user?.name ?? 'Doctor'}",
                              style: AppStyles.semi20white,
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: height * 0.005),
                            Text(
                              "د. ${user?.name ?? ''}",
                              style: AppStyles.w800white.copyWith(
                                  color: Colors.white.withOpacity(0.9)),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: height * 0.008),
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                user?.specialization ?? '',
                                style: AppStyles.w800white.copyWith(
                                    fontSize: 14),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: height * 0.015),

                      // Search Bar
                      GestureDetector(
                        onTap: () async {
                          await Navigator.pushNamed(
                              context, SearchPatientScreen.route);
                          if (context.mounted) {
                            context.read<RecordsCubit>().getDoctorRecords();
                          }
                        },
                        child: AbsorbPointer(
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.whiteColor,
                              borderRadius: BorderRadius.circular(25),
                            ),
                            child: TextField(
                              enabled: false,
                              decoration: InputDecoration(
                                hintText: "Search Patients by User Name...",
                                prefixIcon: Icon(Icons.search,
                                    color: Colors.grey),
                                border: InputBorder.none,
                                contentPadding:
                                EdgeInsets.symmetric(vertical: 15),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: height * 0.05),
                    ],
                  ),
                ),

                // StatCards
                BlocBuilder<RecordsCubit, RecordsState>(
                  builder: (context, recordState) {
                    final total = recordState is RecordsSuccess
                        ? recordState.records.length.toString()
                        : '0';
                    return Transform.translate(
                      offset: Offset(0, -30),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: width * 0.05),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            StatCard(number: total, label: "Total"),
                            StatCard(number: "0", label: "Today"),
                            StatCard(number: "0", label: "This Week"),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                // Recent Patients Header
                Padding(
                  padding: EdgeInsets.only(
                    left: width * 0.04,
                    right: width * 0.04,
                    bottom: 8,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Recent Patients",
                          style: AppStyles.semi16black),
                      Text(
                          "اسحب لليسار للحذف",
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 11,
                          )),
                    ],
                  ),
                ),

                // Records List
                BlocBuilder<RecordsCubit, RecordsState>(
                  builder: (context, recordState) {
                    if (recordState is RecordsLoading) {
                      return Expanded(
                        child: Center(
                            child: CircularProgressIndicator()),
                      );
                    }
                    if (recordState is RecordsSuccess) {
                      if (recordState.records.isEmpty) {
                        return Expanded(
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.medical_services_outlined,
                                    size: 60, color: Colors.grey),
                                SizedBox(height: 16),
                                Text("لا يوجد مرضى",
                                    style: TextStyle(color: Colors.grey)),
                              ],
                            ),
                          ),
                        );
                      }
                      return Expanded(
                        child: ListView.builder(
                          padding: EdgeInsets.symmetric(
                            horizontal: width * 0.04,
                            vertical: 4,
                          ),
                          itemCount: recordState.records.length,
                          itemBuilder: (context, index) {
                            final record = recordState.records[index];
                            return Dismissible(
                              key: Key(record.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: EdgeInsets.only(right: 20),
                                margin: EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: Column(
                                  mainAxisAlignment:
                                  MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.delete,
                                        color: Colors.white, size: 28),
                                    Text("حذف",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                        )),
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
                                        Icon(Icons.warning_amber,
                                            color: Colors.red),
                                        SizedBox(width: 8),
                                        Text("تأكيد الحذف"),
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
                                        child: Text("إلغاء",
                                            style: TextStyle(
                                                color: Colors.grey)),
                                      ),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.red),
                                        onPressed: () {
                                          confirm = true;
                                          Navigator.pop(context);
                                        },
                                        child: Text("حذف",
                                            style: TextStyle(
                                                color: Colors.white)),
                                      ),
                                    ],
                                  ),
                                );
                                return confirm;
                              },
                              onDismissed: (direction) {
                                context.read<RecordsCubit>()
                                    .deleteRecord(record.id);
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
                        ),
                      );
                    }
                    return Expanded(
                        child: Center(child: Text("لا يوجد مرضى")));
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}