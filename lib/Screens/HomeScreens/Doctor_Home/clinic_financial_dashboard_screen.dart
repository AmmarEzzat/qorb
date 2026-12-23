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
  bool _argsInitialized = false;

  static const Set<String> _completedStatuses = {'completed', 'done'};

  double _resolveFee(AppointmentModel apt, double doctorPrice) {
    if (apt.consultationFee > 0) return apt.consultationFee;
    if (apt.clinicId != null && apt.clinicId!.isNotEmpty) {
      for (final c in _clinics) {
        if (c.id == apt.clinicId && c.consultationFee > 0) {
          return c.consultationFee;
        }
      }
    }
    return doctorPrice > 0 ? doctorPrice : 0.0;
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_argsInitialized) {
      _argsInitialized = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map) {
        final period = args['period']?.toString();
        if (period == 'today' || period == 'week' || period == 'month') {
          _selectedPeriod = period!;
        }
        final clinicId = args['clinicId']?.toString();
        if (clinicId != null && clinicId.isNotEmpty) {
          _clinicId = clinicId;
        }
      }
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

  String get _periodTitle {
    switch (_selectedPeriod) {
      case 'today':
        return 'أرباح اليوم';
      case 'month':
        return 'أرباح آخر 30 يوم';
      default:
        return 'أرباح آخر 7 أيام';
    }
  }

  @override
  Widget build(BuildContext context) {
    final deepBlue = Color.lerp(AppColors.blueColor, Colors.black, 0.24)!;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.blueColor, deepBlue],
            ),
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        title: const Text(
          "لوحة أرباح وتقارير العيادة",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 18.5,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Period Selector Tabs
            _buildPeriodTabs(),

            if (_clinics.length > 1) ...[
              const SizedBox(height: 12),
              _buildClinicChips(),
            ],

            const SizedBox(height: 14),

            // Main KPI Cards
            BlocBuilder<AppointmentCubit, AppointmentState>(
              builder: (context, aptState) {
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
                final doctorPrice = context
                        .watch<AuthCubit>()
                        .currentUser
                        ?.consultationPrice ??
                    0.0;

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
                  if (_completedStatuses.contains(apt.status)) {
                    validVisits++;
                    totalRevenue += _resolveFee(apt, doctorPrice);
                  }
                }

                final avgFee =
                    validVisits > 0 ? (totalRevenue / validVisits) : 0;

                return Column(
                  children: [
                    // Hero Total Revenue Card
                    _buildHeroRevenueCard(
                      totalRevenue: totalRevenue,
                      validVisits: validVisits,
                      avgFee: avgFee.toDouble(),
                    ),

                    const SizedBox(height: 12),

                    // Summary KPI Cards Grid
                    Row(
                      children: [
                        Expanded(
                          child: _buildMetricCard(
                            title: "عدد الكشوفات",
                            value: "$validVisits مريض",
                            icon: Icons.people_alt_outlined,
                            color: AppColors.blueColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildMetricCard(
                            title: "الروشتات الصادرة",
                            value: "${filteredRecords.length} روشتة",
                            icon: Icons.description_outlined,
                            color: const Color(0xFF4F46E5),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildMetricCard(
                            title: "متوسط الكشف",
                            value: "${avgFee.toStringAsFixed(0)} ج.م",
                            icon: Icons.insights_outlined,
                            color: const Color(0xFFD97706),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Interactive Financial Bar Chart (Weekly or Monthly)
                    _selectedPeriod == 'month'
                        ? _buildMonthlyChartCard(allApts)
                        : _buildWeeklyChartCard(allApts),

                    const SizedBox(height: 16),

                    if (_clinics.length > 1 && _clinicId == null) ...[
                      _buildClinicBreakdown(filteredApts, doctorPrice),
                      const SizedBox(height: 16),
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

  Widget _buildHeroRevenueCard({
    required double totalRevenue,
    required int validVisits,
    required double avgFee,
  }) {
    final deepTeal = Color.lerp(Colors.teal, Colors.black, 0.28)!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Colors.teal.shade500, deepTeal],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.teal.withValues(alpha: 0.24),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _periodTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  "إجمالي الدخل (الكشوفات المكتملة فقط)",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "${totalRevenue.toStringAsFixed(0)} ج.م",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              color: Colors.white,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodTabs() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EEF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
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
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey.shade700,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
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
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8EEF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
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
      dayDates[i] =
          "${targetDate.day.toString().padLeft(2, '0')}/${targetDate.month.toString().padLeft(2, '0')}";
      dayRevenues[i] = 0;
      dayVisits[i] = 0;

      for (var apt in apts) {
        try {
          final aptDate = DateTime.parse(apt.date);
          final isSameDay = aptDate.year == targetDate.year &&
              aptDate.month == targetDate.month &&
              aptDate.day == targetDate.day;

          if (isSameDay && _completedStatuses.contains(apt.status)) {
            final fee = _resolveFee(apt, doctorPrice);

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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8EEF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.045),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF4F46E5).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.calendar_month_outlined,
                  color: Color(0xFF4F46E5),
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  "أرباح وتواريخ الشهر (30 يوم)",
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: Color(0xFF0F172A),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF4F46E5).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  "تحليل شهري",
                  style: TextStyle(
                    color: Color(0xFF4F46E5),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24, color: Color(0xFFF1F5F9)),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: SizedBox(
              height: 174,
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
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF4F46E5),
                          ),
                        ),
                        const SizedBox(height: 4),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 26,
                          height: 100 * heightFactor,
                          decoration: BoxDecoration(
                            gradient: rev > 0
                                ? const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0xFF6366F1),
                                      Color(0xFF4338CA),
                                    ],
                                  )
                                : null,
                            color: rev > 0 ? null : const Color(0xFFE2E8F0),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(8),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: rev > 0
                                ? const Color(0xFFEEF2FF)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            dateLabel,
                            style: TextStyle(
                              fontSize: 10,
                              color: rev > 0
                                  ? const Color(0xFF312E81)
                                  : Colors.grey.shade700,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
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
    final Map<int, double> dayRevenues = {
      0: 0,
      1: 0,
      2: 0,
      3: 0,
      4: 0,
      5: 0,
      6: 0,
    };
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

          if (isSameDay && _completedStatuses.contains(apt.status)) {
            final fee = _resolveFee(apt, doctorPrice);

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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8EEF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.045),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.blueColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.bar_chart_rounded,
                  color: AppColors.blueColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  "أداء أرباح آخر 7 أيام",
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: Color(0xFF0F172A),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.blueColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  "تحليل أسبوعي",
                  style: TextStyle(
                    color: AppColors.blueColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24, color: Color(0xFFF1F5F9)),
          SizedBox(
            height: 168,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (index) {
                final rev = dayRevenues[index] ?? 0;
                final visits = dayVisits[index] ?? 0;
                final heightFactor = (rev / maxRevenue).clamp(0.08, 1.0);
                final dayLabel = dayLabels[index] ?? '';

                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      rev > 0 ? rev.toStringAsFixed(0) : "",
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.teal,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 24,
                      height: 100 * heightFactor,
                      decoration: BoxDecoration(
                        gradient: rev > 0
                            ? LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.teal.shade400,
                                  Colors.teal.shade700,
                                ],
                              )
                            : null,
                        color: rev > 0 ? null : const Color(0xFFE2E8F0),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: rev > 0
                            ? Colors.teal.shade50
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        dayLabel,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: rev > 0
                              ? Colors.teal.shade900
                              : Colors.grey.shade700,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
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
        .where((a) => _completedStatuses.contains(a.status))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "سجل التحصيلات الحالية",
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15.5,
                color: Color(0xFF0F172A),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE8EEF5)),
              ),
              child: Text(
                "${validApts.length} معاملة",
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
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
              final fee = _resolveFee(apt, doctorPrice);

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE8EEF5)),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.035),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.teal.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.person_outline_rounded,
                        color: Colors.teal,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            apt.patientName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            "${apt.date} • ${apt.time}",
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 11.5,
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
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                            color: Colors.teal,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: apt.statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            apt.statusAr,
                            style: TextStyle(
                              color: apt.statusColor,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      padding: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.red.withValues(alpha: 0.08),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: Colors.red, size: 18),
                      onPressed: () {
                        DialogUtils.showDeleteConfirm(
                          context: context,
                          message:
                              "مسح هذه المعاملة \"${apt.patientName}\" من تقرير العيادة المالي؟",
                          onConfirm: () {
                            context
                                .read<AppointmentCubit>()
                                .deleteAppointment(apt.id);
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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? AppColors.blueColor : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected
                    ? AppColors.blueColor
                    : const Color(0xFFE2E8F0),
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: AppColors.blueColor.withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.grey.shade700,
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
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
    final rows = <String, List<double>>{}; // [إيراد، عدد]

    for (final a in apts) {
      if (!_completedStatuses.contains(a.status)) continue;
      final name = (a.clinicName ?? '').trim().isEmpty
          ? 'بدون عيادة'
          : a.clinicName!.trim();
      final fee = _resolveFee(a, doctorPrice);
      final cur = rows.putIfAbsent(name, () => [0, 0]);
      cur[0] += fee;
      cur[1] += 1;
    }

    final entries = rows.entries.toList()
      ..sort((a, b) => b.value[0].compareTo(a.value[0]));
    if (entries.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8EEF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.045),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.teal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.local_hospital_outlined,
                    color: Colors.teal, size: 18),
              ),
              const SizedBox(width: 10),
              const Text(
                'الإيرادات حسب العيادة',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const Divider(height: 22, color: Color(0xFFF1F5F9)),
          for (final e in entries)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE8EEF5)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      e.key,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  Text(
                    '${e.value[1].toInt()} كشف',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${e.value[0].toStringAsFixed(0)} ج.م',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Colors.teal,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
