import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_list_screen.dart';

import 'dart:io';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_profile/patient_drawer.dart';
import 'package:shafy/Screens/notification/notification_screen.dart';
import 'package:shafy/Screens/notification/notification_services.dart';
import 'package:shafy/features/view_model/record_state.dart';
import 'package:shafy/utils/dialog_utils.dart';
import '../../../features/view_model/auth_cubit.dart';
import '../../../features/view_model/auth_state.dart';
import '../../../utils/Colors.dart';
import '../../../utils/app_Styles.dart';
import '../../../widget/medication_card.dart';
import '../../../widget/stat_card.dart';
import 'medical_record_card.dart';

class PatientHomeScreen extends StatefulWidget {
  static String route = "PatientHomeScreen";
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  File? _profileImage;

  @override
  void initState() {
    super.initState();
    context.read<AuthCubit>().getCurrentUser();
    context.read<RecordsCubit>().getPatientRecords();
  }

  // Future<void> pickImage() async {
  //   final picker = ImagePicker();
  //   final picked = await picker.pickImage(source: ImageSource.gallery);
  //   if (picked != null) {
  //     setState(() => _profileImage = File(picked.path));
  //     context.read<AuthCubit>().uploadProfileImage(File(picked.path));
  //   }
  // }

  void showSetReminderDialog(
      BuildContext context,
      String medicineName,
      String dose,
      int frequency,
      ) {
    List<TimeOfDay> times = List.generate(
      frequency,
          (i) => TimeOfDay(hour: 8 + (i * (24 ~/ frequency)), minute: 0),
    );

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text("Set Reminder / تحديد مواعيد"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("$medicineName - $frequency مرات يومياً"),
              SizedBox(height: 16),
              ...List.generate(
                frequency,
                    (i) => ListTile(
                  title: Text("الجرعة ${i + 1}: ${times[i].format(context)}"),
                  trailing: Icon(Icons.edit),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: times[i],
                    );
                    if (picked != null) {
                      setState(() => times[i] = picked);
                    }
                  },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("إلغاء"),
            ),
            ElevatedButton(
              onPressed: () async {
                // حفظ في Firestore
                await FirebaseFirestore.instance
                    .collection('reminders')
                    .add({
                  'patientId': FirebaseAuth.instance.currentUser!.uid,
                  'medicineName': medicineName,
                  'dose': dose,
                  'frequency': frequency,
                  'times': times.map((t) =>
                  '${t.hour}:${t.minute.toString().padLeft(2, '0')}').toList(),
                  'createdAt': Timestamp.now(),
                });

                // Schedule الـ notifications
                for (int i = 0; i < times.length; i++) {
                  await NotificationService.scheduleDailyNotification(
                    id: (DateTime.now().millisecondsSinceEpoch % 2147483647) + i,
                    medicineName: medicineName,
                    dose: dose,
                    hour: times[i].hour,
                    minute: times[i].minute,
                  );
                }

                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("تم تحديد مواعيد التذكير ✅")),
                );
              },
              child: Text("حفظ"),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        final user = context.read<AuthCubit>().currentUser;

        return Scaffold(
          drawer: PatientDrawer(),
          backgroundColor: Colors.grey.shade100,
          resizeToAvoidBottomInset: false,
          body: Column(
            children: [
              Container(
                width: double.infinity,
                padding: EdgeInsetsGeometry.only(
                  bottom: height * 0.001,
                  left: width * 0.03,
                  right: width * 0.03,
                  top: height * 0.02,
                ),
                decoration: BoxDecoration(
                  color: AppColors.greenColor,
                  borderRadius: BorderRadiusGeometry.only(
                    bottomLeft: Radius.circular(35),
                    bottomRight: Radius.circular(35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: height * 0.025),

                    // Menu + Notification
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

                        // Notification Icon مع Counter حقيقي
                        StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('records')
                              .where('patientId',
                              isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                              .where('status', isEqualTo: 'pending')
                              .snapshots(),
                          builder: (context, snapshot) {
                            final count = snapshot.data?.docs.length ?? 0;
                            return GestureDetector(
                              onTap: () async {
                                await Navigator.pushNamed(
                                    context, NotificationsScreen.route);
                                if (context.mounted) {
                                  context.read<RecordsCubit>().getPatientRecords();
                                }
                              },
                              child: Stack(
                                children: [
                                  Icon(Icons.notifications_outlined,
                                      color: Colors.white, size: 30),
                                  if (count > 0)
                                    Positioned(
                                      right: 0,
                                      top: 0,
                                      child: Container(
                                        padding: EdgeInsets.all(3),
                                        decoration: BoxDecoration(
                                          color: Colors.red,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text(
                                            '$count',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                            )),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),

                    SizedBox(height: height * 0.024),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 45,
                            backgroundColor: Colors.white,
                            child: Icon(
                              Icons.person,
                              color: AppColors.blueColor,
                              size: 40,
                            ),
                          ),

                          SizedBox(height: height * 0.02),

                          Text(
                            user?.name ?? 'Patient',
                            style: AppStyles.semi20white,
                            textAlign: TextAlign.center,
                          ),

                          SizedBox(height: height * 0.01),

                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              "@${user?.username ?? ''}  •  age: ${user?.age ?? ''}",
                              style: AppStyles.w800white.copyWith(fontSize: 14),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: height * 0.04),
                  ],
                ),
              ),

              BlocBuilder<RecordsCubit, RecordsState>(
                builder: (context, state) {
                  final recordsCount = state is RecordsSuccess
                      ? state.records.length.toString()
                      : '0';

                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: width * 0.05),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        StatCard(number: recordsCount, label: "Records"),
                        StatCard(number: "0", label: "Visits"),
                        StatCard(number: "0", label: "Reminders"),
                      ],
                    ),
                  );

                },
              ),
              GestureDetector(
                onTap: () => Navigator.pushNamed(
                    context, DoctorsListScreen.route),
                child: Container(
                  margin: EdgeInsets.only(bottom: 16),
                  padding: EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.greenColor,
                        AppColors.greenColor.withOpacity(0.7),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.local_hospital_outlined,
                          color: Colors.white, size: 28),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("ابحث عن طبيب",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                )),
                            Text("تصفح أطباء شافي واحجز موعد",
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                )),
                          ],
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios,
                          color: Colors.white, size: 16),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: width * 0.05),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Today's Medications
                      Text("Today's Medications",
                          style: AppStyles.semi16black),
                      SizedBox(height: 8),

                      BlocBuilder<RecordsCubit, RecordsState>(
                        builder: (context, recordState) {
                          if (recordState is RecordsSuccess) {
                            final allMedicines = recordState.records
                                .expand((record) => record.medicines)
                                .toList();

                            if (allMedicines.isEmpty) {
                              return Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Center(
                                    child: Text("لا يوجد أدوية اليوم")),
                              );
                            }

                            return ListView.builder(
                              shrinkWrap: true,
                              physics: NeverScrollableScrollPhysics(),
                              itemCount: allMedicines.length,
                              itemBuilder: (context, index) {
                                final medicine = allMedicines[index];
                                return MedicineCard(
                                  name: medicine['name'] ?? '',
                                  dose: medicine['dose'] ?? '',
                                  time: medicine['timing'] ?? '',
                                  onSetReminder: () => showSetReminderDialog(
                                    context,
                                    medicine['name'] ?? '',
                                    medicine['dose'] ?? '',
                                    int.tryParse(
                                        medicine['frequency']?.toString() ?? '1'
                                    ) ?? 1,
                                  ),
                                );
                              },
                            );
                          }
                          return SizedBox(height: height * 0.04);
                        },
                      ),

                      SizedBox(height: height * 0.02),

                      // Medical Records
                      Text("Medical Records",
                          style: AppStyles.semi16black),
                      SizedBox(height: 8),

                      BlocBuilder<RecordsCubit, RecordsState>(
                        builder: (context, recordState) {
                          if (recordState is RecordsLoading) {
                            return Center(child: CircularProgressIndicator());
                          }
                          if (recordState is RecordsSuccess) {
                            if (recordState.records.isEmpty) {
                              return Center(
                                  child: Text("لا يوجد سجلات طبية"));
                            }
                            return ListView.builder(
                              shrinkWrap: true,
                              physics: NeverScrollableScrollPhysics(),
                              itemCount: recordState.records.length,
                              itemBuilder: (context, index) {
                                final record = recordState.records[index];
                                return
                                  MedicalRecordCard(
                                    title: record.diagnosis,
                                    type: "Prescription",
                                    doctor: "Dr. ${record.doctorName}",
                                    date: record.date.toString().substring(0, 10),
                                    record: record,
                                    showDelete: true, // ← للمريض
                                    onDelete: () {
                                      DialogUtils.showDeleteConfirm(
                                        context: context,
                                        message: "هل تريد حذف هذا السجل الطبي؟\nلن تتمكن من استعادته.",
                                        onConfirm: () {
                                          context.read<RecordsCubit>().deletePatientRecord(record.id);
                                        },
                                      );
                                    },
                                  );
                              },
                            );
                          }
                          return SizedBox(height: height * 0.07);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}