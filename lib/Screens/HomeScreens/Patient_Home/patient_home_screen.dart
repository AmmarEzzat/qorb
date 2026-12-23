import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_list_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/medical_record_details/medical_record_details_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_profile/patient_appointment_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_profile/patient_drawer.dart';
import 'package:shafy/Screens/diabetic_chart/diabetic_charts_screen.dart';
import 'package:shafy/Screens/medicine_reminders/medicine_reminder_screen.dart';
import 'package:shafy/Screens/notification/notification_screen.dart';
import 'package:shafy/Screens/prescriptions/prescriptionsscreen.dart';
import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/diabetic_chart/view_model/diabetic_chart_cubit.dart';
import 'package:shafy/features/rating/rating_cupit.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/auth_state.dart';
import 'package:shafy/features/view_model/record_state.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/appoinment_format.dart';
import 'package:shafy/utils/dialog_utils.dart';
import 'package:shafy/utils/medicine_adherence.dart';
import 'package:shafy/widget/home_action_grid.dart';
import 'package:shafy/widget/medication_card.dart';
import 'package:shafy/widget/once_stream_builder.dart';
import 'package:shafy/widget/prescription_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/notifications/notification_service.dart';
import '../Doctor_Home/widget/shimer_box.dart';

class PatientHomeScreen extends StatefulWidget {
  static String route = "PatientHomeScreen";
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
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
    final dayOfYear = DateTime.now()
        .difference(DateTime(DateTime.now().year, 1, 1))
        .inDays;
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
              borderRadius: BorderRadius.circular(AppSizes.radiusLG),
            ),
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
                      onTap: () =>
                          setDialogState(() => selectedRating = i + 1.0),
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
                  FirebaseFirestore.instance
                      .collection('appointments')
                      .doc(apt.id)
                      .update({'isRated': true});
                },
                child:
                    const Text("لاحقاً", style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.greenColor,
                ),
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
                child: const Text(
                  "إرسال التقييم",
                  style: TextStyle(color: Colors.white),
                ),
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
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Row(
            children: [
              Text("💧", style: TextStyle(fontSize: AppSizes.xl2)),
              AppSpacing.wSM,
              Text(
                l10n.welldoneYoucompletedyourgoalfortoday,
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      );
    }
  }

// فوق في الملف:
// import 'package:flutter/services.dart';

  int _remainingDays(DateTime prescriptionStart, int prescriptionDays) {
    final now = DateTime.now();
    // UTC عشان تغيير التوقيت الصيفي ما يبوّظش الحساب
    final today = DateTime.utc(now.year, now.month, now.day);
    final end = DateTime.utc(
      prescriptionStart.year,
      prescriptionStart.month,
      prescriptionStart.day + prescriptionDays,
    );
    return end.difference(today).inDays;
  }

  void showSetReminderDialog(
      BuildContext context,
      String medicineName,
      String dose,
      int frequency, {
        required DateTime prescriptionStart,
        required int prescriptionDays,
      }) {
    final remaining = _remainingDays(prescriptionStart, prescriptionDays);
    if (remaining <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('مدة الدواء ده خلصت')),
      );
      return;
    }

    final int maxDays = remaining.clamp(1, 30);

    List<TimeOfDay> times = List.generate(
      frequency,
          (i) => TimeOfDay(hour: 8 + (i * (24 ~/ frequency)), minute: 0),
    );
    int durationDays = maxDays; // الافتراضي = كل المتبقي
    final durationController = TextEditingController(text: '$maxDays');

    // الـ chips: الأرقام الأقل من المتبقي + المتبقي نفسه
    final chipDays = <int>{
      ...[3, 5, 7, 10, 30].where((d) => d < maxDays),
      maxDays,
    }.toList()
      ..sort();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusXL),
          ),
          title: Text(
            l10n.setreminderdates,
            textAlign: TextAlign.right,
            style: AppStyles.h3,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "$medicineName - $frequency مرات يومياً",
                  style: AppStyles.bodyMD,
                ),
                AppSpacing.hLG,
                Text("مدة العلاج (أيام):", style: AppStyles.labelLG),
                AppSpacing.hSM,
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final d in chipDays)
                        _dayChip("$d", d, durationDays, (v) {
                          setState(() {
                            durationDays = v;
                            durationController.text = v.toString();
                          });
                        }),
                    ],
                  ),
                ),
                AppSpacing.hSM,
                TextField(
                  controller: durationController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textAlign: TextAlign.center,
                  onChanged: (v) {
                    durationDays = int.tryParse(v) ?? 0;
                    setState(() {});
                  },
                  decoration: InputDecoration(
                    labelText: l10n.designateddays,
                    suffixText: l10n.day,
                    errorText: (durationDays < 1 || durationDays > maxDays)
                        ? 'من 1 إلى $maxDays يوم'
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                    ),
                  ),
                ),
                AppSpacing.hLG,
                Container(
                  padding: AppSpacing.cardPaddingSM,
                  decoration: BoxDecoration(
                    color: AppColors.greenColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.event_available_outlined,
                        color: AppColors.greenColor,
                        size: AppSizes.iconSM,
                      ),
                      AppSpacing.wSM,
                      Text(
                        "ينتهي التذكير: ${_formatEndDate(durationDays)}",
                        style: AppStyles.bodySM
                            .copyWith(color: AppColors.greenColor),
                      ),
                    ],
                  ),
                ),
                AppSpacing.hLG,
                Text(l10n.dosageschedule, style: AppStyles.labelLG),
                ...List.generate(
                  frequency,
                      (i) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      "الجرعة ${i + 1}: ${times[i].format(context)}",
                      style: AppStyles.bodyMD,
                    ),
                    trailing: Icon(
                      Icons.edit,
                      size: AppSizes.iconSM,
                      color: AppColors.blueColor,
                    ),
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
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.greenColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                ),
              ),
              onPressed: () async {
                // 1) الـ validation الأول قبل أي جدولة أو حفظ
                if (durationDays < 1 || durationDays > maxDays) return;

                final uid = FirebaseAuth.instance.currentUser!.uid;
                final now = DateTime.now();
                final startDate = now;
                final endDate =
                DateTime(now.year, now.month, now.day + durationDays);
                final timeStrings = times
                    .map((t) =>
                '${t.hour}:${t.minute.toString().padLeft(2, '0')}')
                    .toList();

                // بلوك IDs فريد لكل تذكير
                final blockBase =
                    ((now.millisecondsSinceEpoch ~/ 1000) % 10000000) * 200;

                // 2) الجدولة الأول عشان نجمع الـ IDs
                final List<int> notifIds = [];
                for (int i = 0; i < times.length; i++) {
                  final ids =
                  await NotificationService.scheduleMedicineForDuration(
                    baseId: blockBase + (i * durationDays),
                    medicineName: medicineName,
                    dose: dose,
                    hour: times[i].hour,
                    minute: times[i].minute,
                    durationDays: durationDays,
                    startDate: startDate,
                  );
                  notifIds.addAll(ids);
                }

                // 3) الحفظ في Firestore
                await FirebaseFirestore.instance.collection('reminders').add({
                  'patientId': uid,
                  'medicineName': medicineName,
                  'dose': dose,
                  'frequency': frequency,
                  'times': timeStrings,
                  'durationDays': durationDays,
                  'startDate': Timestamp.fromDate(startDate),
                  'endDate': Timestamp.fromDate(endDate),
                  'isActive': true,
                  'isManual': false,
                  'notificationIds': notifIds,
                  'createdAt': Timestamp.now(),
                  'taken': {},
                });

                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("✅ تذكير لمدة $durationDays يوم"),
                      backgroundColor: AppColors.greenColor,
                    ),
                  );
                }
              },
              child: Text(
                l10n.save,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dayChip(
    String label,
    int value,
    int selected,
    Function(int) onTap,
  ) {
    final isSelected = selected == value;
    return GestureDetector(
      onTap: () => onTap(value),
      child: Container(
        margin: EdgeInsets.only(left: AppSizes.spaceXS),
        padding: EdgeInsets.symmetric(
          horizontal: AppSizes.spaceMD,
          vertical: AppSizes.spaceXS,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.greenColor : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(AppSizes.radiusSM),
          border: Border.all(
            color: isSelected ? AppColors.greenColor : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey,
            fontSize: AppSizes.sm,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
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
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final topPad = MediaQuery.of(context).padding.top;
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final deepGreen = Color.lerp(AppColors.greenColor, Colors.black, 0.28)!;
    final headerHeight = topPad + 236.0;

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        final user = context.read<AuthCubit>().currentUser;
        final username = (user?.username ?? '').trim();

        return Scaffold(
          drawer: PatientDrawer(),
          backgroundColor: const Color(0xFFF4F7FB),
          resizeToAvoidBottomInset: false,
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ━━━ Header + Floating StatCards ━━━
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      height: headerHeight,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.greenColor,
                            Color.lerp(AppColors.greenColor, deepGreen, 0.52)!,
                            deepGreen,
                          ],
                        ),
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(36),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(36),
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                              top: -40,
                              right: -35,
                              child: _DecorCircle(
                                size: 160,
                                color: Colors.white.withValues(alpha: 0.08),
                              ),
                            ),
                            Positioned(
                              bottom: -35,
                              left: -40,
                              child: _DecorCircle(
                                size: 140,
                                color: Colors.white.withValues(alpha: 0.06),
                              ),
                            ),
                            Positioned(
                              top: 65,
                              left: 35,
                              child: _DecorCircle(
                                size: 72,
                                color: AppColors.blueColor
                                    .withValues(alpha: 0.16),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            const SizedBox(height: 8),

                            // Top bar: Menu + Brand pill + Notifications
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Builder(
                                  builder: (ctx) => Material(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    shape: const CircleBorder(),
                                    child: InkWell(
                                      onTap: () => Scaffold.of(ctx).openDrawer(),
                                      customBorder: const CircleBorder(),
                                      child: Container(
                                        width: 42,
                                        height: 42,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.28),
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.menu_rounded,
                                          color: Colors.white,
                                          size: 22,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.25),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 22,
                                        height: 22,
                                        padding: const EdgeInsets.all(3),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(7),
                                        ),
                                        child: Image.asset(
                                          'assets/images/qorb icon.png',
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, _, _) => const Icon(
                                            Icons.health_and_safety_rounded,
                                            size: 14,
                                            color: AppColors.greenColor,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                      Text(
                                        l10n.appName,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Notification Badge
                                OnceStreamBuilder<QuerySnapshot>(
                                  identity: 'pending_records_$uid',
                                  createStream: () => FirebaseFirestore.instance
                                      .collection('records')
                                      .where('patientId', isEqualTo: uid)
                                      .where('status', isEqualTo: 'pending')
                                      .snapshots(),
                                  builder: (context, snapshot) {
                                    final count =
                                        snapshot.data?.docs.length ?? 0;
                                    return Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        Material(
                                          color: Colors.white
                                              .withValues(alpha: 0.16),
                                          shape: const CircleBorder(),
                                          child: InkWell(
                                            onTap: () async {
                                              await Navigator.pushNamed(
                                                context,
                                                NotificationsScreen.route,
                                              );
                                              if (context.mounted) {
                                                context
                                                    .read<RecordsCubit>()
                                                    .getPatientRecords();
                                              }
                                            },
                                            customBorder: const CircleBorder(),
                                            child: Container(
                                              width: 42,
                                              height: 42,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.28),
                                                ),
                                              ),
                                              child: const Icon(
                                                Icons.notifications_outlined,
                                                color: Colors.white,
                                                size: 22,
                                              ),
                                            ),
                                          ),
                                        ),
                                        if (count > 0)
                                          Positioned(
                                            right: -2,
                                            top: -2,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 5,
                                                vertical: 1.5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.redColor,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                border: Border.all(
                                                  color: Colors.white,
                                                  width: 1.5,
                                                ),
                                              ),
                                              child: Text(
                                                '$count',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            // Patient Profile Info
                            if (user == null)
                              Column(
                                children: [
                                  ShimmerBox(
                                    width: 76,
                                    height: 76,
                                    borderRadius: BorderRadius.circular(38),
                                  ),
                                  const SizedBox(height: 10),
                                  const ShimmerBox(width: 130, height: 18),
                                  const SizedBox(height: 6),
                                  ShimmerBox(
                                    width: 120,
                                    height: 24,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ],
                              )
                            else
                              Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color:
                                            Colors.white.withValues(alpha: 0.65),
                                        width: 2.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.16),
                                          blurRadius: 16,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: CircleAvatar(
                                      radius: 36,
                                      backgroundColor: Colors.white,
                                      child: user.photoUrl != null
                                          ? ClipOval(
                                              child: Image.network(
                                                user.photoUrl!,
                                                width: 72,
                                                height: 72,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, _, _) =>
                                                    const Icon(
                                                  Icons.person_rounded,
                                                  color: AppColors.greenColor,
                                                  size: 34,
                                                ),
                                              ),
                                            )
                                          : const Icon(
                                              Icons.person_rounded,
                                              color: AppColors.greenColor,
                                              size: 34,
                                            ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    user.name ?? l10n.patient,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                    ),
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (username.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.24),
                                        ),
                                      ),
                                      child: Text(
                                        '@$username',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ],
                                ],
                              ),

                            const SizedBox(height: 20),

                            // ━━━ StatCards العائمة ━━━
                            BlocBuilder<RecordsCubit, RecordsState>(
                              builder: (context, state) {
                                final recordsCount = state is RecordsSuccess
                                    ? state.records.length
                                    : 0;
                                final medsCount = state is RecordsSuccess
                                    ? state.records
                                        .expand((r) => r.medicines)
                                        .length
                                    : 0;

                                return Row(
                                  children: [
                                    Expanded(
                                      child: _PatientStatTile(
                                        number: recordsCount.toString(),
                                        label: l10n.prescription,
                                        icon: Icons.description_outlined,
                                        color: AppColors.greenColor,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: _PatientStatTile(
                                        number: medsCount.toString(),
                                        label: l10n.medicines,
                                        icon: Icons.medication_outlined,
                                        color: Colors.orange.shade700,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: BlocBuilder<AppointmentCubit,
                                          AppointmentState>(
                                        builder: (context, aptState) {
                                          int visitsCount = 0;
                                          if (aptState is AppointmentSuccess) {
                                            visitsCount = aptState.appointments
                                                .where((a) =>
                                                    a.status == 'completed')
                                                .length;
                                          }
                                          return _PatientStatTile(
                                            number: visitsCount.toString(),
                                            label: l10n.visits,
                                            icon: Icons.local_hospital_outlined,
                                            color: AppColors.blueColor,
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                // ━━━ Body ━━━
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 16),

                      // ━━━ Next Appointment Card (الفرز المحلي من الـ Cubit + التقييم التلقائي) ━━━
                      BlocBuilder<AppointmentCubit, AppointmentState>(
                        builder: (context, aptState) {
                          if (aptState is! AppointmentSuccess) {
                            return const SizedBox.shrink();
                          }

                          final appointments = aptState.appointments;
                          _checkAndShowPostVisitRating(appointments);

                          final upcoming = appointments
                              .where((a) =>
                                  a.status == 'pending' ||
                                  a.status == 'confirmed')
                              .toList();

                          if (upcoming.isEmpty) return const SizedBox.shrink();

                          upcoming.sort((a, b) {
                            final c = a.date.compareTo(b.date);
                            return c != 0 ? c : a.time.compareTo(b.time);
                          });
                          final next = upcoming.first;
                          final clinic = (next.clinicName ?? '').trim();
                          final deepBlue = Color.lerp(
                            AppColors.blueColor,
                            Colors.black,
                            0.22,
                          )!;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Material(
                              borderRadius: BorderRadius.circular(22),
                              child: InkWell(
                                onTap: () => Navigator.pushNamed(
                                  context,
                                  PatientAppointmentsScreen.route,
                                ),
                                borderRadius: BorderRadius.circular(22),
                                child: Container(
                                  padding: const EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [AppColors.blueColor, deepBlue],
                                    ),
                                    borderRadius: BorderRadius.circular(22),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.blueColor
                                            .withValues(alpha: 0.24),
                                        blurRadius: 16,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.18),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: const Icon(
                                          Icons.event_available_rounded,
                                          color: Colors.white,
                                          size: 26,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              l10n.nextAppointment,
                                              style: TextStyle(
                                                color: Colors.white
                                                    .withValues(alpha: 0.85),
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'د. ${next.doctorName}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w900,
                                                fontSize: 16,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              '${formatDateAr(next.date)} • ${formatTimeAr(next.time)}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            if (clinic.isNotEmpty)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                    top: 3),
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      Icons
                                                          .local_hospital_outlined,
                                                      color: Colors.white
                                                          .withValues(
                                                              alpha: 0.8),
                                                      size: 14,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Flexible(
                                                      child: Text(
                                                        clinic,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          color: Colors.white
                                                              .withValues(
                                                                  alpha: 0.85),
                                                          fontSize: 12.5,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        width: 30,
                                        height: 30,
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.16),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          color: Colors.white,
                                          size: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),

                      // ━━━ Book Doctor CTA Card ━━━
                      Material(
                        borderRadius: BorderRadius.circular(22),
                        child: InkWell(
                          onTap: () => Navigator.pushNamed(
                            context,
                            DoctorsListScreen.route,
                          ),
                          borderRadius: BorderRadius.circular(22),
                          child: Container(
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppColors.greenColor,
                                  Color.lerp(
                                    AppColors.greenColor,
                                    Colors.black,
                                    0.20,
                                  )!,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.greenColor
                                      .withValues(alpha: 0.24),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color:
                                        Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.search_rounded,
                                    color: Colors.white,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l10n.searchDoctor,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        l10n.browseqorbdoctorsandbookanappointment,
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.9),
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color:
                                        Colors.white.withValues(alpha: 0.16),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    color: Colors.white,
                                    size: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // ━━━ اختصارات: مواعيدي / الروشتات / التذكيرات ━━━
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: 2,
                          bottom: 8,
                        ),
                        child: Text(
                          isAr ? 'الخدمات السريعة' : 'Quick Services',
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      HomeActionGrid(
                        actions: [
                          HomeAction(
                            icon: Icons.event_note_rounded,
                            label: l10n.myAppointments,
                            color: AppColors.blueColor,
                            onTap: () => Navigator.pushNamed(
                              context,
                              PatientAppointmentsScreen.route,
                            ),
                          ),
                          HomeAction(
                            icon: Icons.description_outlined,
                            label: l10n.prescriptions,
                            color: AppColors.greenColor,
                            onTap: () => Navigator.pushNamed(
                              context,
                              PrescriptionsScreen.route,
                            ),
                          ),
                          HomeAction(
                            icon: Icons.alarm_rounded,
                            label: l10n.allreminders,
                            color: Colors.orange.shade700,
                            onTap: () => Navigator.pushNamed(
                              context,
                              MedicineReminderScreen.route,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // ━━━ Health Tip ━━━
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.teal.withValues(alpha: 0.24),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A)
                                  .withValues(alpha: 0.04),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.teal.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.lightbulb_outline_rounded,
                                color: Color(0xFF0F766E),
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _todayTip,
                                style: const TextStyle(
                                  color: Color(0xFF1E293B),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // ━━━ Water Reminder Card ━━━
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.blueColor.withValues(alpha: 0.22),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A)
                                  .withValues(alpha: 0.04),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: AppColors.blueColor
                                        .withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: const Icon(
                                    Icons.water_drop_rounded,
                                    color: AppColors.blueColor,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        "اشربت مياهك النهارده؟",
                                        style: TextStyle(
                                          color: Color(0xFF0F172A),
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      Text(
                                        "$_waterCups / $_targetCups أكواب",
                                        style: const TextStyle(
                                          color: AppColors.blueColor,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_waterCups < _targetCups)
                                  Material(
                                    color: AppColors.blueColor,
                                    borderRadius: BorderRadius.circular(12),
                                    child: InkWell(
                                      onTap: _addWaterCup,
                                      borderRadius: BorderRadius.circular(12),
                                      child: const Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 8,
                                        ),
                                        child: Text(
                                          "+ كوب",
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.greenColor
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.check_circle_rounded,
                                          color: AppColors.greenColor,
                                          size: 16,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          "مكتمل",
                                          style: TextStyle(
                                            color: AppColors.greenColor,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: _waterCups / _targetCups,
                                backgroundColor: const Color(0xFFE2E8F0),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.blueColor,
                                ),
                                minHeight: 7,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(
                                _targetCups,
                                (i) => Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 3),
                                  child: Icon(
                                    i < _waterCups
                                        ? Icons.water_drop_rounded
                                        : Icons.water_drop_outlined,
                                    size: 18,
                                    color: i < _waterCups
                                        ? AppColors.blueColor
                                        : const Color(0xFFCBD5E1),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ━━━ Diabetic Reports ━━━
                      BlocBuilder<DiabeticChartCubit, DiabeticChartState>(
                        builder: (context, chartState) {
                          final count = (chartState is DiabeticChartsLoaded)
                              ? chartState.charts.length
                              : 0;

                          if (count == 0) return const SizedBox.shrink();

                          return Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: Material(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              child: InkWell(
                                onTap: () {
                                  Navigator.pushNamed(
                                    context,
                                    DiabeticChartsScreen.route,
                                    arguments: {'isDoctorView': false},
                                  );
                                },
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: const Color(0xFF0B5345)
                                          .withValues(alpha: 0.22),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF0F172A)
                                            .withValues(alpha: 0.04),
                                        blurRadius: 14,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0B5345)
                                              .withValues(alpha: 0.10),
                                          borderRadius:
                                              BorderRadius.circular(13),
                                        ),
                                        child: const Icon(
                                          Icons.monitor_heart_outlined,
                                          color: Color(0xFF0B5345),
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'تقارير السكري الطبية',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 14.5,
                                                color: Color(0xFF0F172A),
                                              ),
                                            ),
                                            Text(
                                              'لديك $count تقرير للمتابعة',
                                              style: const TextStyle(
                                                color: Color(0xFF64748B),
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0B5345)
                                              .withValues(alpha: 0.10),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: const Text(
                                          'عرض الكل',
                                          style: TextStyle(
                                            color: Color(0xFF0B5345),
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 16),

                      // ━━━ Today's Medicines ━━━
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            l10n.todayMedicines,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pushNamed(
                              context,
                              MedicineReminderScreen.route,
                            ),
                            child: Text(
                              l10n.allreminders,
                              style: const TextStyle(
                                color: AppColors.greenColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),

                      BlocBuilder<RecordsCubit, RecordsState>(
                        builder: (context, recordState) {
                          if (recordState is RecordsSuccess) {
                            final allMedicines =
                                recordState.records.expand((record) {
                              return record.medicines
                                  .asMap()
                                  .entries
                                  .map((entry) {
                                final med =
                                    Map<String, dynamic>.from(entry.value);
                                med['recordId'] = record.id;
                                med['patientId'] = record.patientId;
                                med['startDate'] = record.date;
                                med['medicineIndex'] = entry.key;
                                return med;
                              });
                            }).toList();

                            final activeMedicines =
                                allMedicines.where((medicine) {
                              final startDate =
                                  medicine['startDate'] as DateTime? ??
                                      DateTime.now();
                              final durationDays = parseDurationDays(
                                  medicine['duration']?.toString());
                              return isMedicineActive(startDate, durationDays);
                            }).toList();

                            if (activeMedicines.isEmpty) {
                              return _EmptySectionCard(
                                icon: Icons.medication_outlined,
                                text: l10n.therearenomedicinestoday,
                              );
                            }

                            return Column(
                              children: activeMedicines
                                  .map(
                                    (medicine) => MedicineCard(
                                      name: medicine['name'] ?? '',
                                      dose: medicine['dose'] ?? '',
                                      time: medicine['timing'] ?? '',
                                      instructions:
                                          medicine['instructions']?.toString(),
                                      recordId: medicine['recordId'] ?? '',
                                      medicineIndex:
                                          medicine['medicineIndex'] ?? 0,
                                      patientId: medicine['patientId'] ?? '',
                                      startDate: medicine['startDate'] ??
                                          DateTime.now(),
                                      durationDays: parseDurationDays(
                                          medicine['duration']?.toString()),
                                      totalTimesPerDay:
                                          parseTimesPerDay(medicine),
                                      onSetReminder: () => showSetReminderDialog(
                                        context,
                                        medicine['name'] ?? '',
                                        medicine['dose'] ?? '',
                                        parseTimesPerDay(medicine),
                                        prescriptionStart: medicine['startDate'] ?? DateTime.now(),
                                        prescriptionDays: parseDurationDays(medicine['duration']?.toString()),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),

                      const SizedBox(height: 14),

                      // ━━━ Recent Prescriptions ━━━
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            l10n.latestprescriptions,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pushNamed(
                              context,
                              PrescriptionsScreen.route,
                            ),
                            child: Text(
                              l10n.viewAll,
                              style: const TextStyle(
                                color: AppColors.greenColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),

                      BlocBuilder<RecordsCubit, RecordsState>(
                        builder: (context, recordState) {
                          if (recordState is RecordsSuccess) {
                            if (recordState.records.isEmpty) {
                              return _EmptySectionCard(
                                icon: Icons.description_outlined,
                                text: l10n.noPrescriptions,
                              );
                            }

                            final recentRecords =
                                recordState.records.take(3).toList();

                            return Column(
                              children: recentRecords
                                  .map(
                                    (record) => PrescriptionCard(
                                      record: record,
                                      onTap: () => Navigator.pushNamed(
                                        context,
                                        MedicalRecordDetailsScreen.route,
                                        arguments: record,
                                      ),
                                      onDelete: () {
                                        DialogUtils.showDeleteConfirm(
                                          context: context,
                                          message: l10n
                                              .doyouwanttodeletethisprescription,
                                          onConfirm: () => context
                                              .read<RecordsCubit>()
                                              .deletePatientRecord(record.id),
                                        );
                                      },
                                    ),
                                  )
                                  .toList(),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),

                      SizedBox(height: bottomPad + AppSizes.h(3)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DecorCircle extends StatelessWidget {
  final double size;
  final Color color;

  const _DecorCircle({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _PatientStatTile extends StatelessWidget {
  final String number;
  final String label;
  final IconData icon;
  final Color color;

  const _PatientStatTile({
    required this.number,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8EEF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(height: 6),
          Text(
            number,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: color,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySectionCard extends StatelessWidget {
  final IconData icon;
  final String text;

  const _EmptySectionCard({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8EEF5)),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 24, color: const Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
