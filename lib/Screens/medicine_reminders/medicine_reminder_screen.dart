
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/reminders/reminder_cupit.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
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
  AppLocalizations get l10n => AppLocalizations.of(context)!;
  bool _allTakenMessageShown = false;

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'MedicineReminderScreen',
      screenClass: 'MedicineReminderScreen',
    );
    context.read<ReminderCubit>().getReminders();
  }

  void _showFinalDoseMessage() {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusXL)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("🌙", style: TextStyle(fontSize: 50)),
            AppSpacing.hLG,
            Text(
              l10n.youhavecompletedyourdosesfortoday,
              style: AppStyles.h3,

              textAlign: TextAlign.center,
            ),
            AppSpacing.hSM,
            Text(
              "اللهم اشفِه شفاءً لا يُغادر سقماً،\nولا يُبقي ألماً 🤲",
              style: AppStyles.bodyMD.copyWith(
                  color: Colors.grey, height: 1.8),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.greenColor,
                minimumSize: Size(AppSizes.w(40), AppSizes.btnSM),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
              ),
              onPressed: () => Navigator.pop(dialogContext),
              child: Text("آمين 🤍",
                  style: AppStyles.labelMDWhite),
            ),
          ),
          AppSpacing.hSM,
        ],
      ),
    );
  }

  void _showAddManualReminder() {
    final nameController = TextEditingController();
    final doseController = TextEditingController();
    int frequency = 1;
    int durationDays = 7; // Default
    List<TimeOfDay> times = [TimeOfDay(hour: 8, minute: 0)];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppSizes.radiusXXL))),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: AppSizes.spaceLG,
            right: AppSizes.spaceLG,
            top: AppSizes.spaceLG,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Center(
                  child: Container(
                    width: AppSizes.avatarMD,
                    height: AppSizes.spaceXS,
                    decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
                  ),
                ),
                AppSpacing.hLG,
                Text(l10n.addmedicationreminder,
                    style: TextStyle(
                        fontSize: AppSizes.xl, fontWeight: FontWeight.bold)),
                AppSpacing.hLG,

                TextField(
                  controller: nameController,
                  keyboardType: TextInputType.text,
                  textAlign: TextAlign.right,
                  decoration: InputDecoration(
                    labelText: l10n.namemedicine,
                    alignLabelWithHint: true,
                    prefixIcon:
                        Icon(Icons.medication_outlined, size: AppSizes.iconMD),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                  ),
                ),
                AppSpacing.hMD,

                TextField(
                  controller: doseController,
                  keyboardType: TextInputType.text,
                  textAlign: TextAlign.right,
                  decoration: InputDecoration(
                    labelText: l10n.dosageeg500mg,
                    alignLabelWithHint: true,
                    prefixIcon:
                        Icon(Icons.science_outlined, size: AppSizes.iconMD),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                  ),
                ),
                AppSpacing.hMD,

                // ← مدة العلاج
                Text(l10n.durationoftreatmentdays,
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: AppSizes.md)),
                AppSpacing.hSM,
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _dayChipSmall("3", 3, durationDays,
                          (v) => setState(() => durationDays = v)),
                      _dayChipSmall("5", 5, durationDays,
                          (v) => setState(() => durationDays = v)),
                      _dayChipSmall("7", 7, durationDays,
                          (v) => setState(() => durationDays = v)),
                      _dayChipSmall("10", 10, durationDays,
                          (v) => setState(() => durationDays = v)),
                      _dayChipSmall("30", 30, durationDays,
                          (v) => setState(() => durationDays = v)),
                    ],
                  ),
                ),
                AppSpacing.hMD,

                // عدد المرات
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                        onPressed: () {
                          if (frequency < 6) {
                            setState(() {
                              frequency++;
                              times.add(
                                  TimeOfDay(hour: 8 + (frequency * 4), minute: 0));
                            });
                          }
                        },
                        icon: Icon(Icons.add_circle_outline,
                            color: AppColors.greenColor, size: AppSizes.iconMD)),
                    Text("$frequency",
                        style: TextStyle(
                            fontSize: AppSizes.xl, fontWeight: FontWeight.bold)),
                    IconButton(
                        onPressed: () {
                          if (frequency > 1) {
                            setState(() {
                              frequency--;
                              times.removeLast();
                            });
                          }
                        },
                        icon: Icon(Icons.remove_circle_outline,
                            size: AppSizes.iconMD)),
                    Text(l10n.numberoftimesperday,
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: AppSizes.md)),
                  ],
                ),

                // أوقات التذكير
                ...List.generate(
                    frequency,
                    (i) => ListTile(
                          trailing: Icon(Icons.access_time,
                              color: AppColors.greenColor, size: AppSizes.iconSM),
                          title: Text(
                              "الجرعة ${i + 1}: ${times[i].format(context)}",
                              textAlign: TextAlign.right,
                              style: TextStyle(fontSize: AppSizes.md)),
                          leading: Icon(Icons.edit, size: AppSizes.iconSM),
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

                AppSpacing.hLG,

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.greenColor,
                      padding: EdgeInsets.symmetric(vertical: AppSizes.spaceLG),
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppSizes.radiusMD)),
                    ),
                    onPressed: () {
                      if (nameController.text.isEmpty) return;

                      context.read<ReminderCubit>().addManualReminder(
                            medicineName: nameController.text.trim(),
                            dose: doseController.text.trim(),
                            frequency: frequency,
                            durationDays: durationDays,
                            times: times
                                .map((t) =>
                                    '${t.hour}:${t.minute.toString().padLeft(2, '0')}')
                                .toList(),
                          );
                      Navigator.pop(context);
                    },
                    child: Text(l10n.savethereminder,
                        style: TextStyle(
                            color: Colors.white, fontSize: AppSizes.lg)),
                  ),
                ),
                AppSpacing.hXX,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dayChipSmall(
      String label, int value, int selected, Function(int) onTap) {
    final isSelected = selected == value;
    return GestureDetector(
      onTap: () => onTap(value),
      child: Container(
        margin: EdgeInsets.only(left: AppSizes.spaceXS),
        padding: EdgeInsets.symmetric(
            horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceXS),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.greenColor : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(AppSizes.radiusSM),
          border: Border.all(
              color: isSelected ? AppColors.greenColor : Colors.grey.shade300),
        ),
        child: Text(label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey,
              fontSize: AppSizes.sm,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            )),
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
              Text(l10n.medicineReminders, style: AppStyles.semi20white),

            ],
          ),
        ),
        body: BlocConsumer<ReminderCubit, ReminderState>(
          listener: (context, state) {
            if (state is ReminderSuccess && state.reminders.isNotEmpty) {
              final now = DateTime.now();
              final dateKey = "${now.year}-${now.month}-${now.day}";
              
              // فلترة التذكيرات النشطة فقط (التي لم تنتهِ مدتها بعد)
              final activeReminders = state.reminders.where((r) {
                if (r['endDate'] == null) return true; // لو مفيش تاريخ نهاية يبقى نشط دايماً
                final endDate = (r['endDate'] as Timestamp).toDate();
                return endDate.isAfter(now.subtract(const Duration(days: 1)));
              }).toList();

              if (activeReminders.isEmpty) return;

              final allTaken = activeReminders.every((r) => 
                (r['taken'] ?? {})[dateKey] == true);

              if (allTaken && !_allTakenMessageShown) {
                _allTakenMessageShown = true;
                _showFinalDoseMessage();
              } else if (!allTaken) {
                _allTakenMessageShown = false;
              }
            }
          },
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
                      AppSpacing.hLG,
                      Text(l10n.noreminders,
                          style: TextStyle(color: Colors.grey, fontSize: AppSizes.lg)),
                      AppSpacing.hSM,
                      Text(l10n.taptoaddamedicationreminder,
                          style: TextStyle(color: Colors.grey, fontSize: AppSizes.md)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: AppSpacing.cardPadding,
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
                    margin: AppSpacing.cardMarginBottom,
                    padding: AppSpacing.cardPadding,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppSizes.radiusLG),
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
                              padding: AppSpacing.cardPaddingSM,
                              decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  shape: BoxShape.circle),
                              child: Icon(Icons.medication,
                                  color: Colors.red, size: AppSizes.iconMD),
                            ),
                            AppSpacing.wMD,
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(reminder['medicineName'] ?? '',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: AppSizes.lg)),
                                      ),
                                      AppSpacing.wSM,
                                      if (isManual)
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: AppSizes.spaceSM, vertical: 2),
                                          decoration: BoxDecoration(
                                              color: Colors.blue.shade50,
                                              borderRadius:
                                              BorderRadius.circular(AppSizes.radiusSM)),
                                          child: Text(l10n.manual,
                                              style: TextStyle(
                                                  color: AppColors.blueColor,
                                                  fontSize: AppSizes.xs)),
                                        ),
                                    ],
                                  ),
                                  Text(reminder[l10n.dose] ?? '',
                                      style: TextStyle(
                                          color: Colors.grey, fontSize: AppSizes.sm)),
                                ],
                              ),
                            ),
                            // Delete
                            IconButton(
                              onPressed: () {
                                DialogUtils.showDeleteConfirm(
                                  context: context,
                                  message: l10n.doyouwanttodeletethisreminder,
                                  onConfirm: () =>
                                      context.read<ReminderCubit>()
                                          .deleteReminder(
                                          reminder['id'], notifIds),
                                );
                              },
                              icon: Icon(Icons.delete_outline,
                                  color: Colors.red, size: AppSizes.iconMD),
                            ),
                          ],
                        ),

                        AppSpacing.hMD,

                        // أوقات التذكير
                        Wrap(
                          spacing: AppSizes.spaceSM,
                          children: times.map((time) => Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceXS),
                            decoration: BoxDecoration(
                                color: AppColors.greenColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.access_time,
                                    size: AppSizes.sm,
                                    color: AppColors.greenColor),
                                AppSpacing.wXS,
                                Text(time,
                                    style: TextStyle(
                                        color: AppColors.greenColor,
                                        fontSize: AppSizes.sm,
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                          )).toList(),
                        ),

                        AppSpacing.hMD,

                        // Mark Taken Button
                        SizedBox(
                          width: double.infinity,
                          child: takenToday
                              ? Container(
                            padding: EdgeInsets.symmetric(
                                vertical: AppSizes.spaceMD),
                            decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius:
                                BorderRadius.circular(AppSizes.radiusMD)),
                            child: Row(
                              mainAxisAlignment:
                              MainAxisAlignment.center,
                              children: [
                                Icon(Icons.check_circle,
                                    color: Colors.green, size: AppSizes.iconSM),
                                AppSpacing.wSM,
                                Text(l10n.themedicationwastakentoday,
                                    style: TextStyle(
                                        color: Colors.green,
                                        fontWeight: FontWeight.bold, fontSize: AppSizes.md)),
                              ],
                            ),
                          )
                              : ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.greenColor,
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(AppSizes.radiusMD)),
                            ),
                            onPressed: () {
                              context.read<ReminderCubit>()
                                  .markTaken(
                                reminder['id'],
                                reminder['medicineName'],
                              );
                            },
                            icon: Icon(Icons.check,
                                color: Colors.white, size: AppSizes.iconSM),
                            label: Text(l10n.themedicationwastaken,
                                style: TextStyle(
                                    color: Colors.white, fontSize: AppSizes.md)),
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
          heroTag: "reminder_fab",
          backgroundColor: AppColors.greenColor,
          onPressed: _showAddManualReminder,
          icon: Icon(Icons.add, color: Colors.white),
          label: Text(l10n.addReminder,
              style: TextStyle(color: Colors.white)),
        ),
      ),
    );
  }
}