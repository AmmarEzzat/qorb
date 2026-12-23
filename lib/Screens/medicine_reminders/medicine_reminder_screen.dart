import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/reminders/reminder_cupit.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/dialog_utils.dart';

class MedicineReminderScreen extends StatefulWidget {
  static const String route = "MedicineReminderScreen";
  const MedicineReminderScreen({super.key});

  @override
  State<MedicineReminderScreen> createState() => _MedicineReminderScreenState();
}

class _MedicineReminderScreenState extends State<MedicineReminderScreen> {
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

  // ───────────────────────── Helpers ─────────────────────────
  /// نفس صيغة المفتاح اللي بيكتبها الـ ReminderCubit (من غير padding).
  String get _todayKey {
    final n = DateTime.now();
    return "${n.year}-${n.month}-${n.day}";
  }

  bool _isActive(Map<String, dynamic> r) {
    final end = r['endDate'];
    if (end is! Timestamp) return true;
    return end.toDate().isAfter(DateTime.now());
  }

  bool _takenToday(Map<String, dynamic> r) {
    final taken = r['taken'];
    return taken is Map && taken[_todayKey] == true;
  }

  int? _daysLeft(Map<String, dynamic> r) {
    final end = r['endDate'];
    if (end is! Timestamp) return null;
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final e = end.toDate();
    final endDay = DateTime.utc(e.year, e.month, e.day);
    final left = endDay.difference(today).inDays;
    return left < 0 ? 0 : left;
  }

  // ───────────────────────── Dialogs ─────────────────────────
  void _showFinalDoseMessage() {
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("🌙", style: TextStyle(fontSize: 50)),
            const SizedBox(height: 14),
            Text(
              l10n.youhavecompletedyourdosesfortoday,
              style: AppStyles.h3,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              "اللهم اشفِه شفاءً لا يُغادر سقماً،\nولا يُبقي ألماً 🤲",
              style: AppStyles.bodyMD.copyWith(color: Colors.grey, height: 1.8),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.greenColor,
                minimumSize: const Size(160, 46),
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () => Navigator.pop(dialogContext),
              child: Text("آمين 🤍", style: AppStyles.labelMDWhite),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  void _showAddManualReminder() {
    final nameController = TextEditingController();
    final doseController = TextEditingController();
    int frequency = 1;
    int durationDays = 7;
    final times = <TimeOfDay>[const TimeOfDay(hour: 8, minute: 0)];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 16),
                Text(l10n.addmedicationreminder,
                    style: const TextStyle(
                        fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),

                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: l10n.namemedicine,
                    prefixIcon: const Icon(Icons.medication_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: doseController,
                  decoration: InputDecoration(
                    labelText: l10n.dosageeg500mg,
                    prefixIcon: const Icon(Icons.science_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),

                const SizedBox(height: 18),
                Text(l10n.durationoftreatmentdays,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [3, 5, 7, 10, 14, 30].map((d) {
                    return ChoiceChip(
                      label: Text('$d'),
                      selected: durationDays == d,
                      selectedColor:
                      AppColors.greenColor.withValues(alpha: 0.2),
                      onSelected: (_) => setSheet(() => durationDays = d),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(l10n.numberoftimesperday,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    IconButton(
                      onPressed: frequency > 1
                          ? () => setSheet(() {
                        frequency--;
                        times.removeLast();
                      })
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text('$frequency',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w800)),
                    IconButton(
                      onPressed: frequency < 6
                          ? () => setSheet(() {
                        frequency++;
                        // الجرعة الجديدة بعد اللي قبلها بـ 4 ساعات (لف على 24)
                        times.add(TimeOfDay(
                            hour: (times.last.hour + 4) % 24,
                            minute: 0));
                      })
                          : null,
                      icon: Icon(Icons.add_circle_outline,
                          color: AppColors.greenColor),
                    ),
                  ],
                ),

                for (var i = 0; i < frequency; i++)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.access_time,
                        color: AppColors.greenColor),
                    title: Text("الجرعة ${i + 1}: ${times[i].format(context)}"),
                    trailing: const Icon(Icons.edit, size: 18),
                    onTap: () async {
                      final picked = await showTimePicker(
                          context: context, initialTime: times[i]);
                      if (picked != null) setSheet(() => times[i] = picked);
                    },
                  ),

                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.greenColor,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      if (nameController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(l10n.namemedicine),
                              backgroundColor: Colors.red),
                        );
                        return;
                      }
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
                      Navigator.pop(sheetContext);
                    },
                    child: Text(l10n.savethereminder,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ───────────────────────── Build ─────────────────────────
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6F8),
        appBar: AppBar(
          backgroundColor: AppColors.greenColor,
          iconTheme: const IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Text(l10n.medicineReminders, style: AppStyles.semi20white),
        ),
        body:
        BlocConsumer<ReminderCubit, ReminderState>(
          listener: (context, state) {
            if (state is ReminderError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.message), backgroundColor: Colors.red),
              );
              return;
            }

            if (state is! ReminderSuccess) return;

            final active = state.reminders.where(_isActive).toList();
            if (active.isEmpty) return;

            final allTaken = active.every(_takenToday);
            if (allTaken && !_allTakenMessageShown) {
              _allTakenMessageShown = true;
              _showFinalDoseMessage();
            } else if (!allTaken) {
              _allTakenMessageShown = false;
            }
          },
          builder: (context, state) {
            if (state is ReminderLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is ReminderError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(state.message, style: const TextStyle(color: Colors.red)),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => context.read<ReminderCubit>().getReminders(),
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              );
            }

            if (state is! ReminderSuccess) return const SizedBox();

            if (state.reminders.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.notifications_none,
                        size: 80, color: Colors.grey.shade300),
                    const SizedBox(height: 14),
                    Text(l10n.noreminders,
                        style: const TextStyle(color: Colors.grey, fontSize: 17)),
                    const SizedBox(height: 6),
                    Text(l10n.taptoaddamedicationreminder,
                        style: const TextStyle(color: Colors.grey, fontSize: 14)),
                  ],
                ),
              );
            }

            final active = state.reminders.where(_isActive).toList();
            final expired = state.reminders.where((r) => !_isActive(r)).toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
              children: [
                if (active.isNotEmpty) _summaryCard(active),
                for (final r in active) _reminderCard(r, active: true),
                if (expired.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                    child: Text('منتهية',
                        style: TextStyle(
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w700)),
                  ),
                  for (final r in expired) _reminderCard(r, active: false),
                ],
              ],
            );
          },
        ),


        floatingActionButton: FloatingActionButton.extended(
          heroTag: "reminder_fab",
          backgroundColor: AppColors.greenColor,
          onPressed: _showAddManualReminder,
          icon: const Icon(Icons.add, color: Colors.white),
          label: Text(l10n.addReminder,
              style: const TextStyle(color: Colors.white)),
        ),
      ),
    );
  }

  // ───────────────────────── Widgets ─────────────────────────
  Widget _summaryCard(List<Map<String, dynamic>> active) {
    final total = active.length;
    final done = active.where(_takenToday).length;
    final progress = total == 0 ? 0.0 : done / total;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          AppColors.greenColor,
          AppColors.greenColor.withValues(alpha: 0.75),
        ]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.medication_liquid_outlined,
                  color: Colors.white, size: 26),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('أدوية النهارده',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16)),
              ),
              Text('$done / $total',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 18)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reminderCard(Map<String, dynamic> reminder, {required bool active}) {
    final takenToday = _takenToday(reminder);
    final times = List<String>.from(reminder['times'] ?? const []);
    final notifIds = List<int>.from(reminder['notificationIds'] ?? const []);
    final isManual = reminder['isManual'] ?? false;
    final dose = (reminder['dose'] ?? '').toString(); // كان بيقرا l10n.dose بالغلط
    final daysLeft = _daysLeft(reminder);

    return Opacity(
      opacity: active ? 1 : 0.55,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: takenToday ? Border.all(color: Colors.green.shade200) : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: Colors.red.shade50, shape: BoxShape.circle),
                  child: const Icon(Icons.medication,
                      color: Colors.red, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(reminder['medicineName'] ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16)),
                          ),
                          if (isManual) ...[
                            const SizedBox(width: 6),
                            _tag(l10n.manual, AppColors.blueColor),
                          ],
                        ],
                      ),
                      if (dose.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(dose,
                              style: TextStyle(
                                  color: Colors.grey.shade600, fontSize: 12.5)),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {
                    DialogUtils.showDeleteConfirm(
                      context: context,
                      message: l10n.doyouwanttodeletethisreminder,
                      onConfirm: () => context
                          .read<ReminderCubit>()
                          .deleteReminder(reminder['id'], notifIds),
                    );
                  },
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                ),
              ],
            ),

            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final t in times)
                  _chip(Icons.access_time, t, AppColors.greenColor),
                if (active && daysLeft != null)
                  _chip(Icons.event_available_outlined,
                      daysLeft == 0 ? 'آخر يوم' : 'باقي $daysLeft يوم',
                      Colors.indigo),
              ],
            ),

            if (active) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: takenToday
                    ? Container(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle,
                          color: Colors.green, size: 18),
                      const SizedBox(width: 6),
                      Text(l10n.themedicationwastakentoday,
                          style: const TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                )
                    : ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.greenColor,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => context.read<ReminderCubit>().markTaken(
                    reminder['id'],
                    reminder['medicineName'],
                  ),
                  icon: const Icon(Icons.check,
                      color: Colors.white, size: 18),
                  label: Text(l10n.themedicationwastaken,
                      style: const TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tag(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(text, style: TextStyle(color: color, fontSize: 11)),
  );

  Widget _chip(IconData icon, String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(text,
            style: TextStyle(
                color: color, fontSize: 12.5, fontWeight: FontWeight.bold)),
      ],
    ),
  );
}