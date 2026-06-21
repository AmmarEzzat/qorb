
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/reminders/reminder_cupit.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/dialog_utils.dart';

class MedicineReminderScreen extends StatefulWidget {
  static const String route = "MedicineReminderScreen";
  const MedicineReminderScreen({super.key});

  @override
  State<MedicineReminderScreen> createState() =>
      _MedicineReminderScreenState();
}

class _MedicineReminderScreenState
    extends State<MedicineReminderScreen> {

  @override
  void initState() {
    super.initState();
    context.read<ReminderCubit>().getReminders();
  }

  void _showAddManualReminder() {
    final nameController = TextEditingController();
    final doseController = TextEditingController();
    int frequency = 1;
    List<TimeOfDay> times = [TimeOfDay(hour: 8, minute: 0)];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16, right: 16, top: 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                SizedBox(height: 16),
                Text("إضافة تذكير دواء",
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                SizedBox(height: 16),

                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: "اسم الدواء",
                    prefixIcon: Icon(Icons.medication_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                SizedBox(height: 12),

                TextField(
                  controller: doseController,
                  decoration: InputDecoration(
                    labelText: "الجرعة (e.g. 500mg)",
                    prefixIcon: Icon(Icons.science_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                SizedBox(height: 12),

                // عدد المرات
                Row(
                  children: [
                    Text("عدد المرات يومياً: ",
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    IconButton(
                        onPressed: () {
                          if (frequency > 1) {
                            setState(() {
                              frequency--;
                              times.removeLast();
                            });
                          }
                        },
                        icon: Icon(Icons.remove_circle_outline)),
                    Text("$frequency",
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                    IconButton(
                        onPressed: () {
                          if (frequency < 6) {
                            setState(() {
                              frequency++;
                              times.add(TimeOfDay(
                                  hour: 8 + (frequency * 4),
                                  minute: 0));
                            });
                          }
                        },
                        icon: Icon(Icons.add_circle_outline,
                            color: AppColors.greenColor)),
                  ],
                ),

                // أوقات التذكير
                ...List.generate(frequency, (i) => ListTile(
                  leading: Icon(Icons.access_time,
                      color: AppColors.greenColor),
                  title: Text("الجرعة ${i + 1}: ${times[i].format(context)}"),
                  trailing: Icon(Icons.edit, size: 18),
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

                SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.greenColor,
                      padding: EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      if (nameController.text.isEmpty) return;

                      context.read<ReminderCubit>()
                          .addManualReminder(
                        medicineName: nameController.text.trim(),
                        dose: doseController.text.trim(),
                        frequency: frequency,
                        times: times.map((t) =>
                        '${t.hour}:${t.minute
                            .toString().padLeft(2, '0')}')
                            .toList(),
                      );
                      Navigator.pop(context);
                    },
                    child: Text("حفظ التذكير",
                        style: TextStyle(
                            color: Colors.white, fontSize: 16)),
                  ),
                ),
                SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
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
              Text("Medicine Reminders", style: AppStyles.semi20white),
              Text("تذكيرات الأدوية", style: AppStyles.w800white),
            ],
          ),
        ),
        body: BlocBuilder<ReminderCubit, ReminderState>(
          builder: (context, state) {
            if (state is ReminderLoading) {
              return Center(child: CircularProgressIndicator());
            }

            if (state is ReminderSuccess) {
              if (state.reminders.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_none,
                          size: 80, color: Colors.grey.shade300),
                      SizedBox(height: 16),
                      Text("لا يوجد تذكيرات",
                          style: TextStyle(color: Colors.grey)),
                      SizedBox(height: 8),
                      Text("اضغط + لإضافة تذكير دواء",
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: EdgeInsets.all(16),
                itemCount: state.reminders.length,
                itemBuilder: (context, index) {
                  final reminder = state.reminders[index];
                  final today = DateTime.now();
                  final dateKey =
                      "${today.year}-${today.month}-${today.day}";
                  final takenToday =
                      (reminder['taken'] ?? {})[dateKey] ?? false;
                  final times = List<String>.from(
                      reminder['times'] ?? []);
                  final notifIds = List<int>.from(
                      reminder['notificationIds'] ?? []);
                  final isManual = reminder['isManual'] ?? false;

                  return Container(
                    margin: EdgeInsets.only(bottom: 12),
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: takenToday
                          ? Border.all(color: Colors.green.shade200)
                          : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  shape: BoxShape.circle),
                              child: Icon(Icons.medication,
                                  color: Colors.red),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(reminder['medicineName'] ?? '',
                                          style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15)),
                                      SizedBox(width: 8),
                                      if (isManual)
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                              color: Colors.blue.shade50,
                                              borderRadius:
                                              BorderRadius.circular(6)),
                                          child: Text("يدوي",
                                              style: TextStyle(
                                                  color: AppColors.blueColor,
                                                  fontSize: 10)),
                                        ),
                                    ],
                                  ),
                                  Text(reminder['dose'] ?? '',
                                      style: TextStyle(
                                          color: Colors.grey, fontSize: 12)),
                                ],
                              ),
                            ),
                            // Delete
                            IconButton(
                              onPressed: () {
                                DialogUtils.showDeleteConfirm(
                                  context: context,
                                  message: "هل تريد حذف هذا التذكير؟",
                                  onConfirm: () =>
                                      context.read<ReminderCubit>()
                                          .deleteReminder(
                                          reminder['id'], notifIds),
                                );
                              },
                              icon: Icon(Icons.delete_outline,
                                  color: Colors.red, size: 20),
                            ),
                          ],
                        ),

                        SizedBox(height: 12),

                        // أوقات التذكير
                        Wrap(
                          spacing: 8,
                          children: times.map((time) => Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                                color: AppColors.greenColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.access_time,
                                    size: 12,
                                    color: AppColors.greenColor),
                                SizedBox(width: 4),
                                Text(time,
                                    style: TextStyle(
                                        color: AppColors.greenColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                          )).toList(),
                        ),

                        SizedBox(height: 12),

                        // Mark Taken Button
                        SizedBox(
                          width: double.infinity,
                          child: takenToday
                              ? Container(
                            padding: EdgeInsets.symmetric(
                                vertical: 10),
                            decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius:
                                BorderRadius.circular(10)),
                            child: Row(
                              mainAxisAlignment:
                              MainAxisAlignment.center,
                              children: [
                                Icon(Icons.check_circle,
                                    color: Colors.green, size: 18),
                                SizedBox(width: 8),
                                Text("تم أخذ الدواء اليوم ✅",
                                    style: TextStyle(
                                        color: Colors.green,
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                          )
                              : ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.greenColor,
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(10)),
                            ),
                            onPressed: () {
                              context.read<ReminderCubit>()
                                  .markTaken(
                                reminder['id'],
                                reminder['medicineName'],
                              );
                            },
                            icon: Icon(Icons.check,
                                color: Colors.white, size: 18),
                            label: Text("تم أخذ الدواء",
                                style: TextStyle(
                                    color: Colors.white)),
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
        floatingActionButton:FloatingActionButton.extended(
          heroTag: "reminder_fab", // ← ضيف
          backgroundColor: AppColors.greenColor,
          onPressed: _showAddManualReminder,
          icon: Icon(Icons.add, color: Colors.white),
          label: Text("إضافة تذكير",
              style: TextStyle(color: Colors.white)),
        ),
      ),
    );
  }
}