import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_list_screen.dart';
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
import '../../../widget/prescription_card.dart';
import '../../../widget/stat_card.dart';
import '../../prescriptions/prescriptionsscreen.dart';
import 'medical_record_details/medical_record_details_screen.dart';
import '../../medicine_reminders/medicine_reminder_screen.dart';

class PatientHomeScreen extends StatefulWidget {
  static String route = "PatientHomeScreen";
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() =>
      _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  int _waterCups = 0;
  final int _targetCups = 8;
  String _today = '';

  // Health Tips
  static const List<String> _healthTips = [
    "💧 اشرب 8 أكواب مياه يومياً للحفاظ على صحتك",
    "🚶 امشي 30 دقيقة يومياً لتحسين صحة قلبك",
    "😴 النوم 7-8 ساعات يومياً يقوي جهازك المناعي",
    "🥗 تناول الخضروات والفواكه في كل وجبة",
    "☀️ تعرض لأشعة الشمس 15 دقيقة يومياً للحصول على فيتامين د",
    "🧘 مارس تمارين التنفس لتقليل التوتر والقلق",
    "🍎 تجنب السكريات المضافة وتناول الفواكه بدلاً منها",
    "🏃 الرياضة المنتظمة تحسن المزاج وتقلل الاكتئاب",
    "🥛 الكالسيوم ضروري لعظامك، تناول منتجات الألبان يومياً",
    "🫁 التنفس العميق يساعد على تقليل ضغط الدم",
  ];

  String get _todayTip {
    final dayOfYear = DateTime.now().difference(
        DateTime(DateTime.now().year, 1, 1)).inDays;
    return _healthTips[dayOfYear % _healthTips.length];
  }

  @override
  void initState() {
    super.initState();
    _today = DateTime.now().toString().substring(0, 10);
    context.read<AuthCubit>().getCurrentUser();
    context.read<RecordsCubit>().getPatientRecords();
    _loadWaterCups();
  }

  Future<void> _loadWaterCups() async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'water_cups_$_today';
    setState(() {
      _waterCups = prefs.getInt(key) ?? 0;
    });
  }

  Future<void> _addWaterCup() async {
    if (_waterCups >= _targetCups) return;
    final prefs = await SharedPreferences.getInstance();
    final key = 'water_cups_$_today';
    final newCount = _waterCups + 1;
    await prefs.setInt(key, newCount);
    setState(() => _waterCups = newCount);

    if (newCount >= _targetCups && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.blue,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          content: Row(
            children: [
              Text("💧", style: TextStyle(fontSize: 20)),
              SizedBox(width: 8),
              Text("أحسنت! اكملت هدفك اليوم 🎉",
                  style: TextStyle(color: Colors.white)),
            ],
          ),
        ),
      );
    }
  }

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
          title: Text("تحديد مواعيد التذكير"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("$medicineName - $frequency مرات يومياً"),
              SizedBox(height: 16),
              ...List.generate(frequency, (i) => ListTile(
                title: Text(
                    "الجرعة ${i + 1}: ${times[i].format(context)}"),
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
              )),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text("إلغاء")),
            ElevatedButton(
                onPressed: () async {
                  await FirebaseFirestore.instance
                      .collection('reminders').add({
                    'patientId': FirebaseAuth
                        .instance.currentUser!.uid,
                    'medicineName': medicineName,
                    'dose': dose,
                    'frequency': frequency,
                    'times': times.map((t) =>
                    '${t.hour}:${t.minute.toString()
                        .padLeft(2, '0')}').toList(),
                    'createdAt': Timestamp.now(),
                  });

                  for (int i = 0; i < times.length; i++) {
                    await NotificationService.scheduleDailyNotification(
                      id: (DateTime.now().millisecondsSinceEpoch
                          % 2147483647) + i,
                      medicineName: medicineName,
                      dose: dose,
                      hour: times[i].hour,
                      minute: times[i].minute,
                    );
                  }

                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("✅ تم تحديد التذكير")));
                  }
                },
                child: Text("حفظ")),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        final user = context.read<AuthCubit>().currentUser;

        return Scaffold(
          drawer: PatientDrawer(),
          backgroundColor: Colors.grey.shade100,
          resizeToAvoidBottomInset: false,
          body: Column(
            children: [
              // ━━━ Header ━━━
              Container(
                width: double.infinity,
                padding: EdgeInsets.only(
                  bottom: height * 0.001,
                  left: width * 0.03,
                  right: width * 0.03,
                  top: height * 0.02,
                ),
                decoration: BoxDecoration(
                  color: AppColors.greenColor,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(35),
                    bottomRight: Radius.circular(35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: height * 0.025),

                    Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        Builder(
                          builder: (context) => InkWell(
                            onTap: () =>
                                Scaffold.of(context).openDrawer(),
                            child: Icon(Icons.menu,
                                color: Colors.white, size: 30),
                          ),
                        ),

                        // Notification Badge
                        StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('records')
                              .where('patientId', isEqualTo: uid)
                              .where('status',
                              isEqualTo: 'pending')
                              .snapshots(),
                          builder: (context, snapshot) {
                            final count =
                                snapshot.data?.docs.length ?? 0;
                            return GestureDetector(
                              onTap: () async {
                                await Navigator.pushNamed(
                                    context,
                                    NotificationsScreen.route);
                                if (context.mounted) {
                                  context.read<RecordsCubit>()
                                      .getPatientRecords();
                                }
                              },
                              child: Stack(
                                children: [
                                  Icon(
                                      Icons.notifications_outlined,
                                      color: Colors.white, size: 30),
                                  if (count > 0)
                                    Positioned(
                                      right: 0, top: 0,
                                      child: Container(
                                        padding: EdgeInsets.all(3),
                                        decoration: BoxDecoration(
                                            color: Colors.red,
                                            shape: BoxShape.circle),
                                        child: Text('$count',
                                            style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 10)),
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

                    Center(
                      child: Column(
                        children: [
                          BlocBuilder<AuthCubit, AuthState>(
                            builder: (_, __) {
                              final u = context
                                  .read<AuthCubit>().currentUser;
                              return CircleAvatar(
                                radius: 45,
                                backgroundColor: Colors.white,
                                backgroundImage: u?.photoUrl != null
                                    ? NetworkImage(u!.photoUrl!)
                                    : null,
                                child: u?.photoUrl == null
                                    ? Icon(Icons.person,
                                    color: AppColors.greenColor,
                                    size: 40)
                                    : null,
                              );
                            },
                          ),

                          SizedBox(height: height * 0.02),

                          Text(
                            user?.name ?? 'Patient',
                            style: AppStyles.semi20white,
                            textAlign: TextAlign.center,
                          ),

                          SizedBox(height: height * 0.01),

                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius:
                              BorderRadius.circular(20),
                            ),
                            child: Text(
                              "@${user?.username ?? ''}  •  age: ${user?.age ?? ''}",
                              style: AppStyles.w800white
                                  .copyWith(fontSize: 14),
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

              // ━━━ StatCards ━━━
              BlocBuilder<RecordsCubit, RecordsState>(
                builder: (context, state) {
                  final recordsCount = state is RecordsSuccess
                      ? state.records.length : 0;
                  final medsCount = state is RecordsSuccess
                      ? state.records
                      .expand((r) => r.medicines).length : 0;

                  return Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: width * 0.05),
                    child: Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        StatCard(
                          number: recordsCount.toString(),
                          label: "روشتات",
                          icon: Icons.description_outlined,
                          color: AppColors.greenColor,
                        ),
                        StatCard(
                          number: medsCount.toString(),
                          label: "أدوية",
                          icon: Icons.medication_outlined,
                          color: Colors.orange,
                        ),
                        // Appointments Count
                        StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('appointments')
                              .where('patientId', isEqualTo: uid)
                              .where('status',
                              isEqualTo: 'completed')
                              .snapshots(),
                          builder: (_, snap) {
                            final visits =
                                snap.data?.docs.length ?? 0;
                            return StatCard(
                              number: visits.toString(),
                              label: "زيارات",
                              icon: Icons.local_hospital_outlined,
                              color: AppColors.blueColor,
                            );
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),

              // ━━━ Body ━━━
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                      horizontal: width * 0.05),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 12),

                      // ━━━ Next Appointment Card ━━━
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('appointments')
                            .where('patientId', isEqualTo: uid)
                            .where('status',
                            whereIn: ['pending', 'confirmed'])
                            .snapshots(),
                        builder: (_, snap) {
                          final docs = snap.data?.docs ?? [];
                          if (docs.isEmpty) return SizedBox();

                          // ← أقرب موعد
                          docs.sort((a, b) =>
                              (a['date'] ?? '').compareTo(
                                  b['date'] ?? ''));
                          final next = docs.first.data()
                          as Map<String, dynamic>;

                          return Container(
                            margin: EdgeInsets.only(bottom: 12),
                            padding: EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                  colors: [
                                    AppColors.blueColor,
                                    AppColors.blueColor
                                        .withOpacity(0.7),
                                  ]),
                              borderRadius:
                              BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.event_available,
                                    color: Colors.white, size: 28),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text("موعدك القادم ⏰",
                                          style: TextStyle(
                                              color: Colors.white70,
                                              fontSize: 12)),
                                      Text(
                                          "د. ${next['doctorName'] ?? ''}"
                                              " • ${next['date'] ?? ''}"
                                              " ${next['time'] ?? ''}",
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          )),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                      // ━━━ Health Tip ━━━
                      Container(
                        margin: EdgeInsets.only(bottom: 12),
                        padding: EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.teal.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: Colors.teal.shade200),
                        ),
                        child: Row(
                          children: [
                            Text("💡",
                                style: TextStyle(fontSize: 22)),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(_todayTip,
                                  style: TextStyle(
                                    color: Colors.teal.shade700,
                                    fontSize: 13,
                                    height: 1.5,
                                  )),
                            ),
                          ],
                        ),
                      ),

                      // ━━━ Water Reminder Card ━━━
                      Container(
                        margin: EdgeInsets.only(bottom: 16),
                        padding: EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: Colors.blue.shade200),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Text("💧",
                                    style: TextStyle(fontSize: 22)),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text("اشربت مياهك النهارده؟",
                                          style: TextStyle(
                                            color: Colors.blue.shade700,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          )),
                                      Text(
                                          "$_waterCups / $_targetCups أكواب",
                                          style: TextStyle(
                                            color: Colors.blue.shade400,
                                            fontSize: 12,
                                          )),
                                    ],
                                  ),
                                ),
                                // ← زرار إضافة كوب
                                if (_waterCups < _targetCups)
                                  GestureDetector(
                                    onTap: _addWaterCup,
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                          color: Colors.blue,
                                          borderRadius:
                                          BorderRadius.circular(8)),
                                      child: Text("+ كوب",
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          )),
                                    ),
                                  )
                                else
                                  Text("✅",
                                      style: TextStyle(fontSize: 22)),
                              ],
                            ),
                            SizedBox(height: 10),
                            // ← Progress Bar
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: _waterCups / _targetCups,
                                backgroundColor:
                                Colors.blue.shade100,
                                valueColor:
                                AlwaysStoppedAnimation<Color>(
                                    Colors.blue),
                                minHeight: 6,
                              ),
                            ),
                            SizedBox(height: 6),
                            // ← أكواب صغيرة
                            Row(
                              mainAxisAlignment:
                              MainAxisAlignment.center,
                              children: List.generate(
                                  _targetCups, (i) => Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 2),
                                child: Text(
                                    i < _waterCups ? "💧" : "🫙",
                                    style: TextStyle(
                                        fontSize: 16)),
                              )),
                            ),
                          ],
                        ),
                      ),

                      // ━━━ Book Doctor Button ━━━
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
                                  AppColors.greenColor
                                      .withOpacity(0.7),
                                ]),
                            borderRadius:
                            BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.local_hospital_outlined,
                                  color: Colors.white, size: 28),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text("ابحث عن طبيب",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        )),
                                    Text(
                                        "تصفح أطباء شافي واحجز موعد",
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

                      // ━━━ Today's Medicines ━━━
                      Row(
                        mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                        children: [
                          Text("أدويتي اليوم 💊",
                              style: AppStyles.semi16black),
                          TextButton(
                            onPressed: () => Navigator.pushNamed(
                                context,
                                MedicineReminderScreen.route),
                            child: Text("كل التذكيرات",
                                style: TextStyle(
                                    color: AppColors.greenColor,
                                    fontSize: 12)),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),

                      BlocBuilder<RecordsCubit, RecordsState>(
                        builder: (context, recordState) {
                          if (recordState is RecordsSuccess) {
                            final allMedicines = recordState.records.expand((record) {
                              return record.medicines.asMap().entries.map((entry) {
                                final med = Map<String, dynamic>.from(entry.value);
                                med['recordId'] = record.id;
                                med['patientId'] = record.patientId;
                                med['startDate'] = record.date;
                                med['medicineIndex'] = entry.key;
                                return med;
                              });
                            }).toList();

                            if (allMedicines.isEmpty) {
                              return Container(
                                padding: EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius:
                                    BorderRadius.circular(14)),
                                child: Center(
                                    child: Text("لا يوجد أدوية اليوم",
                                        style: TextStyle(
                                            color: Colors.grey))),
                              );
                            }

                            return Column(
                              children: allMedicines.map((medicine) =>
                                  MedicineCard(
                                    name: medicine['name'] ?? '',
                                    dose: medicine['dose'] ?? '',
                                    time: medicine['timing'] ?? '',
                                    recordId: medicine['recordId'] ?? '',
                                    medicineIndex: medicine['medicineIndex'] ?? 0,
                                    patientId: medicine['patientId'] ?? '',
                                    startDate: medicine['startDate'] ?? DateTime.now(),
                                    totalTimesPerDay: int.tryParse(
                                        medicine['timing']?.toString()
                                            ?? '1') ?? 1,
                                    onSetReminder: () =>
                                        showSetReminderDialog(
                                          context,
                                          medicine['name'] ?? '',
                                          medicine['dose'] ?? '',
                                          int.tryParse(medicine[
                                          'frequency']?.toString()
                                              ?? '1') ?? 1,
                                        ),
                                  )).toList(),
                            );
                          }
                          return SizedBox();
                        },
                      ),

                      SizedBox(height: 16),

                      // ━━━ Recent Prescriptions ━━━
                      Row(
                        mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                        children: [
                          Text("آخر الروشتات 📋",
                              style: AppStyles.semi16black),
                          TextButton(
                            onPressed: () => Navigator.pushNamed(
                                context,
                                PrescriptionsScreen.route),
                            child: Text("عرض الكل",
                                style: TextStyle(
                                    color: AppColors.greenColor,
                                    fontSize: 12)),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),

                      BlocBuilder<RecordsCubit, RecordsState>(
                        builder: (context, recordState) {
                          if (recordState is RecordsSuccess) {
                            if (recordState.records.isEmpty) {
                              return Container(
                                padding: EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius:
                                    BorderRadius.circular(14)),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Icon(
                                          Icons.description_outlined,
                                          size: 40,
                                          color: Colors.grey.shade300),
                                      SizedBox(height: 8),
                                      Text("لا يوجد روشتات",
                                          style: TextStyle(
                                              color: Colors.grey)),
                                    ],
                                  ),
                                ),
                              );
                            }

                            final recentRecords = recordState
                                .records.take(3).toList();

                            return Column(
                              children: recentRecords.map((record) =>
                                  PrescriptionCard(
                                    record: record,
                                    onTap: () => Navigator.pushNamed(
                                        context,
                                        MedicalRecordDetailsScreen.route,
                                        arguments: record),
                                    onDelete: () {
                                      DialogUtils.showDeleteConfirm(
                                        context: context,
                                        message:
                                        "هل تريد حذف هذه الروشتة؟",
                                        onConfirm: () => context
                                            .read<RecordsCubit>()
                                            .deletePatientRecord(
                                            record.id),
                                      );
                                    },
                                  )).toList(),
                            );
                          }
                          return SizedBox();
                        },
                      ),

                      SizedBox(height: 20),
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