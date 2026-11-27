import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shafy/features/clinics/model/doctor_clinic_model.dart';
import 'package:shafy/features/clinics/view_model/clinics_cubit.dart'
    show fetchDoctorClinics;
import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/record_model.dart';
import 'package:shafy/features/view_model/record_state.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/dialog_utils.dart';
import 'package:shafy/widget/empty_state_widget.dart';

class ClinicFinancialDashboardScreen extends StatefulWidget {
  static const String route = "ClinicFinancialDashboardScreen";

  const ClinicFinancialDashboardScreen({super.key});

  @override
  State<ClinicFinancialDashboardScreen> createState() =>
      _ClinicFinancialDashboardScreenState();
}

class _ClinicFinancialDashboardScreenState
    extends State<ClinicFinancialDashboardScreen> {
  String _selectedPeriod = 'week'; // 'today' | 'week' | 'month'
  List<DoctorClinicModel> _clinics = [];
  String? _clinicId; // null = كل العيادات

  String get _todayStr {
    final now = DateTime.now();
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  @override
  void initState() {
    super.initState();
    // جلب البيانات بدون إجهاد الداتا بيز بتمرير silent: true
    context.read<AppointmentCubit>().getDoctorAppointments(silent: true);
    context.read<RecordsCubit>().getDoctorRecords(silent: true);

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      fetchDoctorClinics(uid, onlyActive: false).then((c) {
        if (mounted) setState(() => _clinics = c);
      });
    }
  }

  bool _isWithinPeriod(String dateStr, String period) {
    try {
      final aptDate = DateTime.parse(dateStr);
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);

      if (period == 'today') {
        return aptDate.year == now.year &&
            aptDate.month == now.month &&
            aptDate.day == now.day;
      } else if (period == 'week') {
        final weekAgo = todayStart.subtract(const Duration(days: 7));
        return aptDate.isAfter(weekAgo) || aptDate.isAtSameMomentAs(weekAgo);
      } else if (period == 'month') {
        final monthAgo = todayStart.subtract(const Duration(days: 30));
        return aptDate.isAfter(monthAgo) || aptDate.isAtSameMomentAs(monthAgo);
      }
    } catch (_) {}
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: AppColors.blueColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        title: const Text(
          "لوحة أرباح وتقارير العيادة 📊",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Period Selector Tabs
            _buildPeriodTabs(),

            if (_clinics.length > 1) ...[
              AppSpacing.hSM,
              _buildClinicChips(),
            ],

            AppSpacing.hMD,

            // Main KPI Cards
            BlocBuilder<AppointmentCubit, AppointmentState>(
              builder: (context, aptState) {
                BlocBuilder<RecordsCubit, RecordsState>(
                  builder: (context, recState) {
                    return const SizedBox();
                  },
                );

                List<AppointmentModel> allApts = [];
                if (aptState is AppointmentSuccess) {
                  allApts = aptState.appointments;
                }

                if (_clinicId != null) {
                  allApts =
                      allApts.where((a) => a.clinicId == _clinicId).toList();
                }

                List<RecordModel> allRecords = [];
                final recState = context.watch<RecordsCubit>().state;
                if (recState is RecordsSuccess) {
                  allRecords = recState.records;
                }

                // سعر الكشف المحدد من بروفايل الدكتور
                final doctorPrice =
                    context.watch<AuthCubit>().currentUser?.consultationPrice ?? 0.0;

                // Filter by period
                final filteredApts = allApts
                    .where((a) => _isWithinPeriod(a.date, _selectedPeriod))
                    .toList();

                final filteredRecords = allRecords
                    .where((r) => _isWithinPeriod(
                        r.date.toString().substring(0, 10), _selectedPeriod))
                    .toList();

                // Compute financial KPI metrics
                double totalRevenue = 0;
                int validVisits = 0;

                for (var apt in filteredApts) {
                  if (['completed', 'confirmed', 'in_consultation', 'done', 'pending']
                      .contains(apt.status)) {
                    validVisits++;
                    final fee = (apt.consultationFee > 0)
                        ? apt.consultationFee
                        : (doctorPrice > 0 ? doctorPrice : 150.0);
                    totalRevenue += fee;
                  }
                }

                final avgFee =
                    validVisits > 0 ? (totalRevenue / validVisits) : 0;

                return Column(
                  children: [
                    // Summary KPI Cards Grid
                    Row(
                      children: [
                        Expanded(
                          child: _buildMetricCard(
                            title: "إجمالي الدخل",
                            value: "${totalRevenue.toStringAsFixed(0)} ج.م",
                            icon: Icons.account_balance_wallet_outlined,
                            color: Colors.teal,
                            bgColor: Colors.teal.shade50,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildMetricCard(
                            title: "عدد الكشوفات",
                            value: "$validVisits مريض",
                            icon: Icons.people_alt_outlined,
                            color: AppColors.blueColor,
                            bgColor: Colors.blue.shade50,
                          ),
                        ),
                      ],
                    ),

                    AppSpacing.hSM,

                    Row(
                      children: [
                        Expanded(
                          child: _buildMetricCard(
                            title: "الروشتات الصادرة",
                            value: "${filteredRecords.length} روشتة",
                            icon: Icons.description_outlined,
                            color: Colors.indigo,
                            bgColor: Colors.indigo.shade50,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildMetricCard(
                            title: "متوسط الكشف",
                            value: "${avgFee.toStringAsFixed(0)} ج.م",
                            icon: Icons.insights_outlined,
                            color: Colors.amber.shade800,
                            bgColor: Colors.amber.shade50,
                          ),
                        ),
                      ],
                    ),

                    AppSpacing.hLG,

                    // Interactive Financial Bar Chart (Weekly or Monthly)
                    _selectedPeriod == 'month'
                        ? _buildMonthlyChartCard(allApts)
                        : _buildWeeklyChartCard(allApts),

                    AppSpacing.hLG,

                    if (_clinics.length > 1 && _clinicId == null) ...[
                      _buildClinicBreakdown(filteredApts, doctorPrice),
                      AppSpacing.hLG,
                    ],

                    // Recent Completed Visits Breakdown
                    _buildRecentVisitsList(filteredApts),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMD),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          _periodTabItem('today', "اليوم"),
          _periodTabItem('week', "هذا الأسبوع"),
          _periodTabItem('month', "هذا الشهر"),
        ],
      ),
    );
  }

  Widget _periodTabItem(String key, String label) {
    final isSelected = _selectedPeriod == key;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedPeriod = key),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.blueColor : Colors.transparent,
            borderRadius: BorderRadius.circular(AppSizes.radiusSM),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey.shade700,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
        border: Border.all(color: color.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          AppSpacing.hSM,
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyChartCard(List<AppointmentModel> apts) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final doctorPrice =
        context.watch<AuthCubit>().currentUser?.consultationPrice ?? 0.0;

    final Map<int, double> dayRevenues = {};
    final Map<int, int> dayVisits = {};
    final Map<int, String> dayDates = {};

    for (var i = 0; i < 30; i++) {
      final targetDate = todayStart.subtract(Duration(days: 29 - i));
      dayDates[i] = "${targetDate.day.toString().padLeft(2, '0')}/${targetDate.month.toString().padLeft(2, '0')}";
      dayRevenues[i] = 0;
      dayVisits[i] = 0;

      for (var apt in apts) {
        try {
          final aptDate = DateTime.parse(apt.date);
          final isSameDay = aptDate.year == targetDate.year &&
              aptDate.month == targetDate.month &&
              aptDate.day == targetDate.day;

          if (isSameDay &&
              ['completed', 'confirmed', 'in_consultation', 'done', 'pending']
                  .contains(apt.status)) {
            final fee = (apt.consultationFee > 0)
                ? apt.consultationFee
                : (doctorPrice > 0 ? doctorPrice : 150.0);

            dayRevenues[i] = (dayRevenues[i] ?? 0) + fee;
            dayVisits[i] = (dayVisits[i] ?? 0) + 1;
          }
        } catch (_) {}
      }
    }

    double maxRevenue = 100;
    for (var r in dayRevenues.values) {
      if (r > maxRevenue) maxRevenue = r;
    }

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(Icons.calendar_month_outlined, color: AppColors.blueColor, size: 20),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        "أرباح وتواريخ الشهر (30 يوم) 📅",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.indigo.shade50,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  "تحليل شهري",
                  style: TextStyle(
                    color: Colors.indigo.shade700,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const Divider(height: 24),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: SizedBox(
              height: 170,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(30, (index) {
                  final rev = dayRevenues[index] ?? 0;
                  final visits = dayVisits[index] ?? 0;
                  final heightFactor = (rev / maxRevenue).clamp(0.08, 1.0);
                  final dateLabel = dayDates[index] ?? '';

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          rev > 0 ? rev.toStringAsFixed(0) : "",
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: Colors.teal,
                          ),
                        ),
                        const SizedBox(height: 4),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 26,
                          height: 100 * heightFactor,
                          decoration: BoxDecoration(
                            color: rev > 0 ? Colors.indigo.shade600 : Colors.grey.shade300,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          decoration: BoxDecoration(
                            color: rev > 0 ? Colors.indigo.shade50 : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            dateLabel,
                            style: TextStyle(
                              fontSize: 10,
                              color: rev > 0 ? Colors.indigo.shade900 : Colors.grey.shade800,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          "$visits كشف",
                          style: TextStyle(
                            fontSize: 9,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getArabicDayName(DateTime date) {
    const arabicDays = {
      DateTime.saturday: 'السبت',
      DateTime.sunday: 'الأحد',
      DateTime.monday: 'الاثنين',
      DateTime.tuesday: 'الثلاثاء',
      DateTime.wednesday: 'الأربعاء',
      DateTime.thursday: 'الخميس',
      DateTime.friday: 'الجمعة',
    };
    return arabicDays[date.weekday] ?? '';
  }

  Widget _buildWeeklyChartCard(List<AppointmentModel> apts) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final doctorPrice =
        context.watch<AuthCubit>().currentUser?.consultationPrice ?? 0.0;

    // Calculate revenue for last 7 days
    final Map<int, double> dayRevenues = {0: 0, 1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0};
    final Map<int, int> dayVisits = {0: 0, 1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0};
    final Map<int, String> dayLabels = {};

    for (var i = 0; i < 7; i++) {
      final targetDate = todayStart.subtract(Duration(days: 6 - i));
      dayLabels[i] = _getArabicDayName(targetDate);

      for (var apt in apts) {
        try {
          final aptDate = DateTime.parse(apt.date);
          final isSameDay = aptDate.year == targetDate.year &&
              aptDate.month == targetDate.month &&
              aptDate.day == targetDate.day;

          if (isSameDay &&
              ['completed', 'confirmed', 'in_consultation', 'done', 'pending']
                  .contains(apt.status)) {
            final fee = (apt.consultationFee > 0)
                ? apt.consultationFee
                : (doctorPrice > 0 ? doctorPrice : 150.0);

            dayRevenues[i] = (dayRevenues[i] ?? 0) + fee;
            dayVisits[i] = (dayVisits[i] ?? 0) + 1;
          }
        } catch (_) {}
      }
    }

    double maxRevenue = 100;
    for (var r in dayRevenues.values) {
      if (r > maxRevenue) maxRevenue = r;
    }

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(Icons.bar_chart, color: AppColors.blueColor, size: 20),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        "أداء أرباح آخر 7 أيام 📈",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  "تحليل أسبوعي",
                  style: TextStyle(
                    color: AppColors.blueColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const Divider(height: 24),

          SizedBox(
            height: 160,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: List.generate(7, (index) {
                final rev = dayRevenues[index] ?? 0;
                final visits = dayVisits[index] ?? 0;
                final heightFactor = (rev / maxRevenue).clamp(0.08, 1.0);
                final dayLabel = dayLabels[index] ?? '';

                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      rev > 0 ? "${rev.toStringAsFixed(0)}" : "",
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 22,
                      height: 100 * heightFactor,
                      decoration: BoxDecoration(
                        color: rev > 0 ? Colors.teal : Colors.grey.shade300,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      decoration: BoxDecoration(
                        color: rev > 0 ? Colors.teal.shade50 : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        dayLabel,
                        style: TextStyle(
                          fontSize: 11,
                          color: rev > 0 ? Colors.teal.shade900 : Colors.grey.shade800,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      "$visits كشف",
                      style: TextStyle(
                        fontSize: 9,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentVisitsList(List<AppointmentModel> apts) {
    final doctorPrice =
        context.watch<AuthCubit>().currentUser?.consultationPrice ?? 0.0;

    final validApts = apts
        .where((a) => ['completed', 'confirmed', 'in_consultation', 'done', 'pending'].contains(a.status))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "سجل التحصيلات الحالية 💳",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            Text(
              "${validApts.length} معاملة",
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
          ],
        ),

        AppSpacing.hSM,

        if (validApts.isEmpty)
          const EmptyStateWidget(
            icon: Icons.receipt_long_outlined,
            title: "لا توجد معاملات مالية بالفترة الحالية",
            message: "ستظهر جميع كشوفات وتحصيلات العيادة هنا تلقائياً.",
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: validApts.length,
            itemBuilder: (context, i) {
              final apt = validApts[i];
              final fee = (apt.consultationFee > 0)
                  ? apt.consultationFee
                  : (doctorPrice > 0 ? doctorPrice : 150.0);

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.teal.shade50,
                      child: const Icon(Icons.person_outline, color: Colors.teal, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            apt.patientName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            "${apt.date} • ${apt.time}",
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          "${fee.toStringAsFixed(0)} ج.م",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Colors.teal,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: apt.statusColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            apt.statusAr,
                            style: TextStyle(
                              color: apt.statusColor,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                      onPressed: () {
                        DialogUtils.showDeleteConfirm(
                          context: context,
                          message: "مسح هذه المعاملة \"${apt.patientName}\" من تقرير العيادة المالي؟",
                          onConfirm: () {
                            context.read<AppointmentCubit>().deleteAppointment(apt.id);
                          },
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildClinicChips() {
    Widget chip(String label, String? id) {
      final selected = _clinicId == id;
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: GestureDetector(
          onTap: () => setState(() => _clinicId = id),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: selected ? AppColors.blueColor : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: selected ? AppColors.blueColor : Colors.grey.shade300),
            ),
            child: Text(label,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.grey.shade700,
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                )),
          ),
        ),
      );
    }

    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          chip('كل العيادات', null),
          for (final c in _clinics) chip(c.name, c.id),
        ],
      ),
    );
  }

  Widget _buildClinicBreakdown(
      List<AppointmentModel> apts, double doctorPrice) {
    const valid = ['completed', 'confirmed', 'in_consultation', 'done', 'pending'];
    final rows = <String, List<double>>{}; // [إيراد، عدد]

    for (final a in apts) {
      if (!valid.contains(a.status)) continue;
      final name = (a.clinicName ?? '').trim().isEmpty
          ? 'بدون عيادة'
          : a.clinicName!.trim();
      final fee = a.consultationFee > 0
          ? a.consultationFee
          : (doctorPrice > 0 ? doctorPrice : 150.0);
      final cur = rows.putIfAbsent(name, () => [0, 0]);
      cur[0] += fee;
      cur[1] += 1;
    }

    final entries = rows.entries.toList()
      ..sort((a, b) => b.value[0].compareTo(a.value[0]));
    if (entries.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('الإيرادات حسب العيادة 🏥',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const Divider(height: 20),
          for (final e in entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(e.key,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  Text('${e.value[1].toInt()} كشف',
                      style: TextStyle(
                          color: Colors.grey.shade600, fontSize: 12)),
                  const SizedBox(width: 12),
                  Text('${e.value[0].toStringAsFixed(0)} ج.م',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.teal)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
