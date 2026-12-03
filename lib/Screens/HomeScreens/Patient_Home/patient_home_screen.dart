import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/rating/rating_cupit.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/appoinment_format.dart';
import 'package:shafy/widget/home_action_grid.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_list_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_profile/patient_drawer.dart';
import 'package:shafy/Screens/organization/browse_organizations_screen.dart';
import 'package:shafy/Screens/notification/notification_screen.dart';
import 'package:shafy/features/diabetic_chart/view_model/diabetic_chart_cubit.dart';
import 'package:shafy/Screens/diabetic_chart/diabetic_charts_screen.dart';
import 'package:shafy/features/view_model/record_state.dart';
import 'package:shafy/utils/dialog_utils.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/auth_state.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/widget/medication_card.dart';
import 'package:shafy/widget/once_stream_builder.dart';
import 'package:shafy/widget/prescription_card.dart';
import 'package:shafy/widget/stat_card.dart';
import 'package:shafy/Screens/prescriptions/prescriptionsscreen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/medical_record_details/medical_record_details_screen.dart';
import 'package:shafy/Screens/medicine_reminders/medicine_reminder_screen.dart';
import 'package:shafy/utils/medicine_adherence.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_profile/patient_appointment_screen.dart';


import '../../../core/notifications/notification_service.dart';
import '../Doctor_Home/widget/shimer_box.dart';

class PatientHomeScreen extends StatefulWidget {
  static String route = "PatientHomeScreen";
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() =>
      _PatientHomeScreenState();
}



class _PatientHomeScreenState extends State<PatientHomeScreen> {
  AppLocalizations get l10n => AppLocalizations.of(context)!;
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

  final Set<String> _dismissedRatingAptIds = {};
  bool _isRatingDialogShowing = false;

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'PatientHomeScreen',
      screenClass: 'PatientHomeScreen',
    );
    _today = DateTime.now().toString().substring(0, 10);
    context.read<AuthCubit>().getCurrentUser();
    context.read<RecordsCubit>().getPatientRecords();
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    if (currentUid != null) {
      context.read<DiabeticChartCubit>().getPatientCharts(currentUid);
    }
    context.read<AppointmentCubit>().getPatientAppointments();
    _loadWaterCups();
    _loadDismissedRatings();
  }

  Future<void> _loadDismissedRatings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('dismissed_rating_apts') ?? [];
      if (mounted) {
        setState(() {
          _dismissedRatingAptIds.addAll(list);
        });
      }
    } catch (_) {}
  }

  Future<void> _saveDismissedRating(String aptId) async {
    _dismissedRatingAptIds.add(aptId);
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('dismissed_rating_apts') ?? [];
      if (!list.contains(aptId)) {
        list.add(aptId);
        await prefs.setStringList('dismissed_rating_apts', list);
      }
    } catch (_) {}
  }

  void _checkAndShowPostVisitRating(List<AppointmentModel> appointments) {
    if (_isRatingDialogShowing) return;
    final unrated = appointments
        .where((a) =>
    a.status == 'completed' &&
        !a.isRated &&
        !_dismissedRatingAptIds.contains(a.id))
        .toList();
    if (unrated.isEmpty) return;

    final apt = unrated.first;
    _isRatingDialogShowing = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      double selectedRating = 5.0;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogCtx) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusLG)),
            title: Text(
              "كيف كانت تجربتك مع د. ${apt.doctorName}؟",
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "لقد اكتملت زيارتك الطبية بنجاح. يرجى تقييم الخدمة لمساعدتنا في تحسين تجربتك.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    5,
                        (i) => GestureDetector(
                      onTap: () => setDialogState(() => selectedRating = i + 1.0),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          i < selectedRating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 36,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  selectedRating == 1
                      ? "سيء جداً 😞"
                      : selectedRating == 2
                      ? "سيء 😕"
                      : selectedRating == 3
                      ? "متوسط 😐"
                      : selectedRating == 4
                      ? "جيد 😊"
                      : "ممتاز 🌟",
                  style: const TextStyle(
                    color: Colors.amber,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  _saveDismissedRating(apt.id);
                  context
                      .read<AppointmentCubit>()
                      .markAppointmentAsRatedLocal(apt.id);
                  _isRatingDialogShowing = false;
                  Navigator.pop(dialogCtx);
                  // حفظ التجاهل بـ Firestore
                  FirebaseFirestore.instance
                      .collection('appointments')
                      .doc(apt.id)
                      .update({'isRated': true});
                },
                child: const Text("لاحقاً", style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.greenColor),
                onPressed: () async {
                  _saveDismissedRating(apt.id);
                  context
                      .read<AppointmentCubit>()
                      .markAppointmentAsRatedLocal(apt.id);
                  final messenger = ScaffoldMessenger.of(context);
                  final appointmentCubit = context.read<AppointmentCubit>();
                  Navigator.pop(dialogCtx);
                  await context.read<RatingCubit>().rateDoctor(
                    doctorId: apt.doctorId,
                    rating: selectedRating,
                    appointmentId: apt.id,
                  );
                  _isRatingDialogShowing = false;
                  if (mounted) {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text("✅ شكراً لك! تم إرسال تقييمك بنجاح"),
                        backgroundColor: AppColors.greenColor,
                      ),
                    );
                    appointmentCubit.getPatientAppointments(silent: true);
                  }
                },
                child: const Text("إرسال التقييم",
                    style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    });
  }

  Future<void> _loadWaterCups() async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'water_cups_$_today';
    if (!mounted) return;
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
    if (!mounted) return;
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
              Text("💧", style: TextStyle(fontSize: AppSizes.xl2)),
              AppSpacing.wSM,
              Text(l10n.welldoneYoucompletedyourgoalfortoday,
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
    int durationDays = 7; // Default
    final durationController = TextEditingController(text: '7');

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSizes.radiusXL)),
          title: Text(l10n.setreminderdates,
              textAlign: TextAlign.right, style: AppStyles.h3),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text("$medicineName - $frequency مرات يومياً",
                    style: AppStyles.bodyMD),
                AppSpacing.hLG,

                // ← مدة العلاج
                Text("مدة العلاج (أيام):", style: AppStyles.labelLG),
                AppSpacing.hSM,

                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      // ← Quick Selectors
                      _dayChip("3", 3, durationDays, (v) => setState(() {
                        durationDays = v;
                        durationController.text = v.toString();
                      })),
                      _dayChip("5", 5, durationDays, (v) => setState(() {
                        durationDays = v;
                        durationController.text = v.toString();
                      })),
                      _dayChip("7", 7, durationDays, (v) => setState(() {
                        durationDays = v;
                        durationController.text = v.toString();
                      })),
                      _dayChip("10", 10, durationDays, (v) => setState(() {
                        durationDays = v;
                        durationController.text = v.toString();
                      })),
                      _dayChip("30", 30, durationDays, (v) => setState(() {
                        durationDays = v;
                        durationController.text = v.toString();
                      })),
                    ],
                  ),
                ),

                AppSpacing.hSM,

                // ← Custom Duration
                TextField(
                  controller: durationController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  onChanged: (v) {
                    durationDays = int.tryParse(v) ?? 7;
                    setState(() {});
                  },
                  decoration: InputDecoration(
                    labelText: l10n.designateddays,
                    suffixText: l10n.day,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                  ),
                ),

                AppSpacing.hLG,

                // انتهاء التذكير
                Container(
                  padding: AppSpacing.cardPaddingSM,
                  decoration: BoxDecoration(
                    color: AppColors.greenColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.event_available_outlined,
                          color: AppColors.greenColor, size: AppSizes.iconSM),
                      AppSpacing.wSM,
                      Text("ينتهي التذكير: ${_formatEndDate(durationDays)}",
                          style: AppStyles.bodySM
                              .copyWith(color: AppColors.greenColor)),
                    ],
                  ),
                ),

                AppSpacing.hLG,

                // مواعيد الجرعات
                Text(l10n.dosageschedule, style: AppStyles.labelLG),
                ...List.generate(
                    frequency,
                        (i) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                          "الجرعة ${i + 1}: ${times[i].format(context)}",
                          style: AppStyles.bodyMD),
                      trailing: Icon(Icons.edit,
                          size: AppSizes.iconSM,
                          color: AppColors.blueColor),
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
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
            ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.greenColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
                ),
                onPressed: () async {
                  final uid = FirebaseAuth.instance.currentUser!.uid;
                  final timeStrings = times
                      .map((t) =>
                  '${t.hour}:${t.minute.toString().padLeft(2, '0')}')
                      .toList();

                  await FirebaseFirestore.instance
                      .collection('reminders')
                      .add({
                    'patientId': uid,
                    'medicineName': medicineName,
                    'dose': dose,
                    'frequency': frequency,
                    'times': timeStrings,
                    'durationDays': durationDays,
                    'startDate': Timestamp.now(),
                    'endDate': Timestamp.fromDate(DateTime.now()
                        .add(Duration(days: durationDays))),
                    'isActive': true,
                    'createdAt': Timestamp.now(),
                    'taken': {},
                  });

                  // Schedule Notifications
                  for (int i = 0; i < times.length; i++) {
                    await NotificationService.scheduleDailyNotification(
                      id: (DateTime.now().millisecondsSinceEpoch % 2147483647) +
                          i,
                      medicineName: medicineName,
                      dose: dose,
                      hour: times[i].hour,
                      minute: times[i].minute,
                    );
                  }

                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text("✅ تذكير لمدة $durationDays يوم"),
                        backgroundColor: AppColors.greenColor));
                  }
                },
                child: Text(l10n.save, style: const TextStyle(color: Colors.white))),
          ],
        ),
      ),
    );
  }

  Widget _dayChip(String label, int value, int selected, Function(int) onTap) {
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

  String _formatEndDate(int days) {
    final endDate = DateTime.now().add(Duration(days: days));
    return '${endDate.day}/${endDate.month}/${endDate.year}';
  }

  @override
  Widget build(BuildContext context) {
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
              // Header
              Container(
                width: double.infinity,
                padding: EdgeInsets.only(
                  bottom: AppSizes.h(0.1),
                  left: AppSizes.w(3),
                  right: AppSizes.w(3),
                  top: AppSizes.h(2),
                ),
                decoration: BoxDecoration(
                  color: AppColors.greenColor,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(AppSizes.radiusXXL),
                    bottomRight: Radius.circular(AppSizes.radiusXXL),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: AppSizes.h(2.5)),

                    Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        Builder(
                          builder: (context) => InkWell(
                            onTap: () =>
                                Scaffold.of(context).openDrawer(),
                            child: Icon(Icons.menu,
                                color: Colors.white, size: AppSizes.iconLG),
                          ),
                        ),

                        // Notification Badge
                        OnceStreamBuilder<QuerySnapshot>(
                          identity: 'pending_records_$uid',
                          createStream: () => FirebaseFirestore.instance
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
                                      color: Colors.white, size: AppSizes.iconLG),
                                  if (count > 0)
                                    Positioned(
                                      right: 0, top: 0,
                                      child: Container(
                                        padding: EdgeInsets.all(AppSizes.spaceXS),
                                        decoration: BoxDecoration(
                                            color: Colors.red,
                                            shape: BoxShape.circle),
                                        child: Text('$count',
                                            style: TextStyle(
                                                color: Colors.white,
                                                fontSize: AppSizes.xs)),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),

                    SizedBox(height: AppSizes.h(2.4)),

                    Center(
                      // لسه اليوزر مجاش من AuthCubit؟ اعرض Skeleton بدل حقول فاضية.
                      // (شلنا الـ BlocBuilder المتكرر جوه هنا - كان بيسمع لنفس
                      // الـ Cubit اللي البره بيسمعله بالظبط، من غير أي فايدة)
                      child: user == null
                          ? Column(
                        children: [
                          ShimmerBox(
                            width: AppSizes.avatarLG * 2,
                            height: AppSizes.avatarLG * 2,
                            borderRadius:
                            BorderRadius.circular(AppSizes.avatarLG),
                          ),
                          SizedBox(height: AppSizes.h(2)),
                          ShimmerBox(width: 130, height: 18),
                          SizedBox(height: AppSizes.h(1)),
                          ShimmerBox(
                            width: 150,
                            height: 26,
                            borderRadius: BorderRadius.circular(AppSizes.radiusXL),
                          ),
                        ],
                      )
                          : Column(
                        children: [
                          CircleAvatar(
                            radius: AppSizes.avatarLG,
                            backgroundColor: Colors.white,
                            child: user.photoUrl != null
                                ? ClipOval(
                              child: Image.network(
                                user.photoUrl!,
                                width: AppSizes.avatarLG * 2,
                                height: AppSizes.avatarLG * 2,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Icon(Icons.person,
                                        color: AppColors.greenColor,
                                        size: AppSizes.iconXL),
                              ),
                            )
                                : Icon(Icons.person,
                                color: AppColors.greenColor,
                                size: AppSizes.iconXL),
                          ),
                          SizedBox(height: AppSizes.h(2)),
                          Text(
                            user.name ?? l10n.patient,
                            style: AppStyles.semi20white,
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: AppSizes.h(1)),
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceXS),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius:
                              BorderRadius.circular(AppSizes.radiusXL),
                            ),
                            child: Text(
                              "${user.username} "
                              // " •  age: ${user.age}"
                                  "",
                              style: AppStyles.w800white
                                  .copyWith(fontSize: AppSizes.md),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: AppSizes.h(4)),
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
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        StatCard(
                          number: recordsCount.toString(),
                          label: l10n.prescription,
                          icon: Icons.description_outlined,
                          color: AppColors.greenColor,
                        ),
                        StatCard(
                          number: medsCount.toString(),
                          label: l10n.medicines,
                          icon: Icons.medication_outlined,
                          color: Colors.orange,
                        ),
                        // Appointments Count (من الفرز المحلي في الذاكرة لتوفير القراءات)
                        BlocBuilder<AppointmentCubit, AppointmentState>(
                          builder: (context, aptState) {
                            int visitsCount = 0;
                            if (aptState is AppointmentSuccess) {
                              visitsCount = aptState.appointments
                                  .where((a) => a.status == 'completed')
                                  .length;
                            }
                            return StatCard(
                              number: visitsCount.toString(),
                              label: l10n.visits,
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
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),

                      // ━━━ Next Appointment Card (الفرز المحلي من الـ Cubit + التقييم التلقائي) ━━━
                      BlocBuilder<AppointmentCubit, AppointmentState>(
                        builder: (context, aptState) {
                          if (aptState is! AppointmentSuccess) return const SizedBox();

                          final appointments = aptState.appointments;
                          // فحص وتفعيل بوب أب التقييم التلقائي عند وجود زيارة مكتملة غير مقيّمة
                          _checkAndShowPostVisitRating(appointments);

                          final upcoming = appointments
                              .where((a) => a.status == 'pending' || a.status == 'confirmed')
                              .toList();

                          if (upcoming.isEmpty) return const SizedBox();

                          // ترتيب حسب أقرب موعد (التاريخ ثم الوقت)
                          upcoming.sort((a, b) {
                            final c = a.date.compareTo(b.date);
                            return c != 0 ? c : a.time.compareTo(b.time);
                          });
                          final next = upcoming.first;
                          final clinic = (next.clinicName ?? '').trim();

                          return GestureDetector(
                            onTap: () => Navigator.pushNamed(
                                context, PatientAppointmentsScreen.route),
                            child: Container(
                              margin: AppSpacing.cardMarginBottom,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [
                                  AppColors.blueColor,
                                  AppColors.blueColor.withValues(alpha: 0.75),
                                ]),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(Icons.event_available,
                                        color: Colors.white, size: 26),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(l10n.nextAppointment,
                                            style: const TextStyle(
                                                color: Colors.white70,
                                                fontSize: 12.5)),
                                        const SizedBox(height: 2),
                                        Text('د. ${next.doctorName}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 16,
                                            )),
                                        const SizedBox(height: 2),
                                        Text(
                                            '${formatDateAr(next.date)} • ${formatTimeAr(next.time)}',
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 13)),
                                        if (clinic.isNotEmpty)
                                          Padding(
                                            padding:
                                            const EdgeInsets.only(top: 2),
                                            child: Row(
                                              children: [
                                                const Icon(
                                                    Icons.local_hospital_outlined,
                                                    color: Colors.white70,
                                                    size: 14),
                                                const SizedBox(width: 4),
                                                Flexible(
                                                  child: Text(clinic,
                                                      maxLines: 1,
                                                      overflow:
                                                      TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                          color: Colors.white70,
                                                          fontSize: 12.5)),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.arrow_forward_ios,
                                      color: Colors.white70, size: 16),
                                ],
                              ),
                            ),
                          );
                        },
                      ),

                      // ━━━ Book Doctor Button ━━━
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(
                            context, DoctorsListScreen.route),
                        child: Container(
                          margin: EdgeInsets.only(bottom: AppSizes.spaceLG),
                          padding: EdgeInsets.all(AppSizes.md),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                                colors: [
                                  AppColors.greenColor,
                                  AppColors.greenColor
                                      .withValues(alpha: 0.7),
                                ]),
                            borderRadius:
                            BorderRadius.circular(AppSizes.radiusLG),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.local_hospital_outlined,
                                  color: Colors.white, size: AppSizes.iconLG),
                              AppSpacing.wMD,
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(l10n.searchDoctor,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: AppSizes.lg,
                                        )),
                                    Text(
                                        l10n.browseqorbdoctorsandbookanappointment,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: AppSizes.sm,
                                        )),
                                  ],
                                ),
                              ),
                              Icon(Icons.arrow_forward_ios,
                                  color: Colors.white, size: AppSizes.iconSM),
                            ],
                          ),
                        ),
                      ),

                      // ━━━ اختصارات: مواعيدي / الروشتات / التذكيرات / المؤسسات ━━━
                      Padding(
                        padding: EdgeInsets.only(bottom: AppSizes.spaceLG),
                        child: HomeActionGrid(actions: [
                          HomeAction(
                            icon: Icons.event_note,
                            label: l10n.myAppointments,
                            color: AppColors.blueColor,
                            onTap: () => Navigator.pushNamed(
                                context, PatientAppointmentsScreen.route),
                          ),
                          HomeAction(
                            icon: Icons.description_outlined,
                            label: l10n.prescriptions,
                            color: AppColors.greenColor,
                            onTap: () => Navigator.pushNamed(
                                context, PrescriptionsScreen.route),
                          ),
                          HomeAction(
                            icon: Icons.alarm,
                            label: l10n.allreminders,
                            color: Colors.orange,
                            onTap: () => Navigator.pushNamed(
                                context, MedicineReminderScreen.route),
                          ),
                          // HomeAction(
                          //   icon: Icons.apartment_outlined,
                          //   label: 'مؤسسات طبية',
                          //   color: Colors.teal,
                          //   onTap: () => Navigator.pushNamed(
                          //       context, BrowseOrganizationsScreen.route),
                          // ),
                        ]),
                      ),

                      // ━━━ Health Tip ━━━
                      Container(
                        margin: AppSpacing.cardMarginBottom,
                        padding: EdgeInsets.all(AppSizes.md),
                        decoration: BoxDecoration(
                          color: Colors.teal.shade50,
                          borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                          border: Border.all(
                              color: Colors.teal.shade200),
                        ),
                        child: Row(
                          children: [
                            Text("💡",
                                style: TextStyle(fontSize: AppSizes.iconMD)),
                            AppSpacing.wMD,
                            Expanded(
                              child: Text(_todayTip,
                                  style: TextStyle(
                                    color: Colors.teal.shade700,
                                    fontSize: AppSizes.md,
                                    height: 1.5,
                                  )),
                            ),
                          ],
                        ),
                      ),

                      // ━━━ Water Reminder Card ━━━
                      Container(
                        margin: EdgeInsets.only(bottom: AppSizes.spaceLG),
                        padding: EdgeInsets.all(AppSizes.md),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                          border: Border.all(
                              color: Colors.blue.shade200),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Text("💧",
                                    style: TextStyle(fontSize: AppSizes.iconMD)),
                                AppSpacing.wMD,
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text("اشربت مياهك النهارده؟",
                                          style: TextStyle(
                                            color: Colors.blue.shade700,
                                            fontWeight: FontWeight.bold,
                                            fontSize: AppSizes.md,
                                          )),
                                      Text(
                                          "$_waterCups / $_targetCups أكواب",
                                          style: TextStyle(
                                            color: Colors.blue.shade400,
                                            fontSize: AppSizes.sm,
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
                                          horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceXS),
                                      decoration: BoxDecoration(
                                          color: Colors.blue,
                                          borderRadius:
                                          BorderRadius.circular(AppSizes.radiusSM)),
                                      child: Text("+ كوب",
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: AppSizes.sm,
                                          )),
                                    ),
                                  )
                                else
                                  Text("✅",
                                      style: TextStyle(fontSize: AppSizes.iconMD)),
                              ],
                            ),
                            AppSpacing.hMD,
                            // ← Progress Bar
                            ClipRRect(
                              borderRadius: BorderRadius.circular(AppSizes.spaceXS),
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
                            AppSpacing.hXS,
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
                                        fontSize: AppSizes.lg)),
                              )),
                            ),
                          ],
                        ),
                      ),

                      BlocBuilder<DiabeticChartCubit, DiabeticChartState>(
                        builder: (context, chartState) {
                          final count = (chartState is DiabeticChartsLoaded)
                              ? chartState.charts.length
                              : 0;

                          if (count == 0) return const SizedBox.shrink();

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.monitor_heart_outlined,
                                          color: AppColors.blueColor, size: 20),
                                      AppSpacing.wSM,
                                      Text(
                                        'تقارير السكري (Diabetic Reports)',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: AppSizes.md,
                                          color: AppColors.blueColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pushNamed(
                                        context,
                                        DiabeticChartsScreen.route,
                                        arguments: {'isDoctorView': false},
                                      );
                                    },
                                    child: const Text('عرض الكل'),
                                  ),
                                ],
                              ),
                              AppSpacing.hSM,
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF0B5345),
                                    side: const BorderSide(color: Color(0xFF0B5345), width: 1.5),
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.pushNamed(
                                      context,
                                      DiabeticChartsScreen.route,
                                      arguments: {'isDoctorView': false},
                                    );
                                  },
                                  icon: const Icon(Icons.history_edu, size: 20),
                                  label: Text(
                                    'عرض تقارير السكري الطبية ($count)',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      // ━━━ Today's Medicines ━━━
                      Row(
                        mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                        children: [
                          Text(l10n.todayMedicines,
                              style: AppStyles.semi16black),
                          TextButton(
                            onPressed: () => Navigator.pushNamed(
                                context,
                                MedicineReminderScreen.route),
                            child: Text(l10n.allreminders,
                                style: TextStyle(
                                    color: AppColors.greenColor,
                                    fontSize: AppSizes.sm)),
                          ),
                        ],
                      ),
                      AppSpacing.hSM,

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

                            // نعرض بس الأدوية اللي مدة علاجها لسه سارية.
                            // كده "أدوية اليوم" فعلاً بتبقى أدوية اليوم، مش
                            // كل دوا اتكتب للمريض من الأول.
                            final activeMedicines = allMedicines.where((medicine) {
                              final startDate =
                                  medicine['startDate'] as DateTime? ?? DateTime.now();
                              final durationDays = parseDurationDays(
                                  medicine['duration']?.toString());
                              return isMedicineActive(startDate, durationDays);
                            }).toList();

                            if (activeMedicines.isEmpty) {
                              return Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius:
                                    BorderRadius.circular(14)),
                                child: Center(
                                    child: Text(l10n.therearenomedicinestoday,
                                        style: const TextStyle(
                                            color: Colors.grey))),
                              );
                            }

                            return Column(
                              children: activeMedicines.map((medicine) =>
                                  MedicineCard(
                                    name: medicine['name'] ?? '',
                                    dose: medicine['dose'] ?? '',
                                    time: medicine['timing'] ?? '',
                                    instructions: medicine['instructions']?.toString(),
                                    recordId: medicine['recordId'] ?? '',
                                    medicineIndex: medicine['medicineIndex'] ?? 0,
                                    patientId: medicine['patientId'] ?? '',
                                    startDate: medicine['startDate'] ?? DateTime.now(),
                                    durationDays: parseDurationDays(
                                        medicine['duration']?.toString()),
                                    totalTimesPerDay: parseTimesPerDay(medicine),
                                    onSetReminder: () =>
                                        showSetReminderDialog(
                                          context,
                                          medicine['name'] ?? '',
                                          medicine['dose'] ?? '',
                                          parseTimesPerDay(medicine),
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
                          Text(l10n.latestprescriptions,
                              style: AppStyles.semi16black),
                          TextButton(
                            onPressed: () => Navigator.pushNamed(
                                context,
                                PrescriptionsScreen.route),
                            child: Text(l10n.viewAll,
                                style: TextStyle(
                                    color: AppColors.greenColor,
                                    fontSize: AppSizes.sm)),
                          ),
                        ],
                      ),
                      AppSpacing.hSM,

                      BlocBuilder<RecordsCubit, RecordsState>(
                        builder: (context, recordState) {
                          if (recordState is RecordsSuccess) {
                            if (recordState.records.isEmpty) {
                              return Container(
                                padding: EdgeInsets.all(AppSizes.spaceXX),
                                decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius:
                                    BorderRadius.circular(AppSizes.radiusLG)),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Icon(
                                          Icons.description_outlined,
                                          size: AppSizes.iconXL,
                                          color: Colors.grey.shade300),
                                      AppSpacing.hSM,
                                      Text(l10n.noPrescriptions,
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
                                        l10n.doyouwanttodeletethisprescription,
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

                      AppSpacing.hXL,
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