import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import '../../utils/Colors.dart';
import '../../utils/app_Styles.dart';

class DoctorScheduleScreen extends StatefulWidget {
  static const String route = "DoctorScheduleScreen";
  const DoctorScheduleScreen({super.key});

  @override
  State<DoctorScheduleScreen> createState() =>
      _DoctorScheduleScreenState();
}

class _DoctorScheduleScreenState extends State<DoctorScheduleScreen> {
  final days = [
    'Saturday', 'Sunday', 'Monday',
    'Tuesday', 'Wednesday', 'Thursday', 'Friday'
  ];
  final daysAr = [
    'السبت', 'الأحد', 'الاثنين',
    'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة'
  ];
  final durations = [15, 20, 30, 45, 60];

  Map<String, Map<String, dynamic>> schedule = {};
  final Map<String, TextEditingController> durationControllers = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'DoctorScheduleScreen',
      screenClass: 'DoctorScheduleScreen',
    );
    _initSchedule();
    _loadExistingSchedule();
  }

  void _initSchedule() {
    for (final day in days) {
      schedule[day] = {
        'isWorking': false,
        'startTime': '09:00',
        'endTime': '17:00',
        'duration': 30,
      };
      durationControllers[day] = TextEditingController(text: '30');
    }
  }

  @override
  void dispose() {
    for (final controller in durationControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadExistingSchedule() async {
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final existing = await context.read<AppointmentCubit>()
          .getDoctorSchedule(uid);

      if (existing.isNotEmpty) {
        setState(() {
          for (final entry in existing.entries) {
            if (schedule.containsKey(entry.key)) {
              schedule[entry.key] = {
                'isWorking': entry.value['isWorking'] ?? false,
                'startTime': entry.value['startTime'] ?? '09:00',
                'endTime': entry.value['endTime'] ?? '17:00',
                'duration': entry.value['appointmentDuration'] ?? 30,
              };
              durationControllers[entry.key]!.text =
                  '${entry.value['appointmentDuration'] ?? 30}';
            }
          }
        });
      }
    } catch (_) {}
    setState(() => isLoading = false);
  }

  Future<void> _pickTime(String day, bool isStart) async {
    final key = isStart ? 'startTime' : 'endTime';
    final parts = (schedule[day]![key] as String).split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1])),
    );
    if (picked != null) {
      setState(() {
        schedule[day]![key] =
        '${picked.hour.toString().padLeft(2, '0')}:'
            '${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: AppColors.blueColor,
          iconTheme: IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Column(
            children: [
              Text("Work Schedule", style: AppStyles.semi20white),
              Text("جدول العمل", style: AppStyles.w800white),
            ],
          ),
        ),
        body: isLoading
            ? Center(child: CircularProgressIndicator())
            : Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: AppSpacing.cardPadding,
                itemCount: days.length,
                itemBuilder: (context, index) {
                  final day = days[index];
                  final dayAr = daysAr[index];
                  final dayData = schedule[day]!;
                  final isWorking = dayData['isWorking'] as bool;

                  return Container(
                    margin: AppSpacing.cardMarginBottom,
                    padding: AppSpacing.cardPadding,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                      border: isWorking
                          ? Border.all(color: AppColors.blueColor)
                          : null,
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(dayAr,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: AppSizes.lg,
                                    )),
                                AppSpacing.wSM,
                                Text(day,
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: AppSizes.sm,
                                    )),
                              ],
                            ),
                            Switch(
                              value: isWorking,
                              activeColor: AppColors.blueColor,
                              onChanged: (val) {
                                setState(() =>
                                schedule[day]!['isWorking'] = val);
                              },
                            ),
                          ],
                        ),

                        if (isWorking) ...[
                          Divider(),
                          Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _pickTime(day, true),
                                  child: Container(
                                    padding: AppSpacing.cardPaddingSM,
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade100,
                                      borderRadius:
                                      BorderRadius.circular(AppSizes.radiusSM),
                                    ),
                                    child: Column(
                                      children: [
                                        Text("من",
                                            style: TextStyle(
                                                color: Colors.grey,
                                                fontSize: AppSizes.xs)),
                                        Text(
                                            dayData['startTime'],
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.blueColor,
                                            )),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              AppSpacing.wSM,
                              Text("→",
                                  style: TextStyle(color: Colors.grey)),
                              AppSpacing.wSM,
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _pickTime(day, false),
                                  child: Container(
                                    padding: AppSpacing.cardPaddingSM,
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade100,
                                      borderRadius:
                                      BorderRadius.circular(AppSizes.radiusSM),
                                    ),
                                    child: Column(
                                      children: [
                                        Text("لحد",
                                            style: TextStyle(
                                                color: Colors.grey,
                                                fontSize: AppSizes.xs)),
                                        Text(
                                            dayData['endTime'],
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.blueColor,
                                            )),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          AppSpacing.hSM,
                          Row(
                            children: [
                              Text("مدة الكشف:",
                                  style: TextStyle(
                                      color: Colors.grey, fontSize: AppSizes.sm)),
                              AppSpacing.wSM,
                              Expanded(
                                child: Wrap(
                                  spacing: 6,
                                  children: durations.map((d) =>
                                      ChoiceChip(
                                        label: Text("${d}د"),
                                        selected: dayData['duration'] == d,
                                        selectedColor: AppColors.blueColor,
                                        labelStyle: TextStyle(
                                          color: dayData['duration'] == d
                                              ? Colors.white : Colors.black,
                                          fontSize: AppSizes.xs,
                                        ),
                                        onSelected: (sel) {
                                          if (sel) {
                                            setState(() {
                                              schedule[day]!['duration'] = d;
                                              durationControllers[day]!.text = '$d';
                                            });
                                          }
                                        },
                                      )).toList(),
                                ),
                              ),
                            ],
                          ),
                          AppSpacing.hSM,
                          TextField(
                            controller: durationControllers[day],
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            decoration: InputDecoration(
                              labelText: 'أو اكتب المدة بالدقائق',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                              ),
                            ),
                            onChanged: (value) {
                              final minutes = int.tryParse(value.trim());
                              if (minutes != null && minutes > 0) {
                                schedule[day]!['duration'] = minutes;
                              }
                            },
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),

            // Save Button
            Padding(
              padding: AppSpacing.cardPadding,
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.blueColor,
                    padding: EdgeInsets.symmetric(vertical: AppSizes.spaceLG),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                  ),
                  onPressed: () async {
                    final hasInvalidDuration = days.any((day) {
                      if (schedule[day]!['isWorking'] != true) return false;
                      final minutes = int.tryParse(durationControllers[day]!.text.trim());
                      return minutes == null || minutes <= 0;
                    });
                    if (hasInvalidDuration) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('اكتب مدة كشف صحيحة بالدقائق')),
                      );
                      return;
                    }
                    setState(() => isLoading = true);
                    for (final entry in schedule.entries) {
                      await context.read<AppointmentCubit>()
                          .saveSchedule(
                        day: entry.key,
                        isWorking: entry.value['isWorking'],
                        startTime: entry.value['startTime'],
                        endTime: entry.value['endTime'],
                        duration: entry.value['duration'],
                      );
                    }
                    setState(() => isLoading = false);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("✅ تم حفظ جدول العمل"),
                          backgroundColor: Colors.green,
                        ),
                      );
                      Navigator.pop(context);
                    }
                  },
                  child: Text("حفظ الجدول",
                      style: TextStyle(
                          color: Colors.white, fontSize: 16)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}