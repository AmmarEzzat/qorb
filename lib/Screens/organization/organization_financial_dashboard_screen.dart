import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/dialog_utils.dart';
import 'package:shafy/widget/empty_state_widget.dart';

class OrganizationFinancialDashboardScreen extends StatefulWidget {
  static const String route = "OrganizationFinancialDashboardScreen";

  const OrganizationFinancialDashboardScreen({super.key});

  @override
  State<OrganizationFinancialDashboardScreen> createState() =>
      _OrganizationFinancialDashboardScreenState();
}

class _OrganizationFinancialDashboardScreenState
    extends State<OrganizationFinancialDashboardScreen> {
  String _selectedPeriod = 'week'; // 'today' | 'week' | 'month'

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
    final orgId = context.watch<AuthCubit>().currentUser?.organizationId ??
        context.watch<OrganizationCubit>().myOrganization?.id;

    if (orgId == null || orgId.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text("لوحة أرباح المؤسسة 📊"),
          backgroundColor: AppColors.blueColor,
        ),
        body: const EmptyStateWidget(
          icon: Icons.domain_disabled_outlined,
          title: "غير مرتبط بمؤسسة طبية",
          message: "حسابك غير مرتبط بمؤسسة طبية حالياً لمتابعة تقاريرها المالية.",
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: AppColors.blueColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        title: const Text(
          "لوحة أرباح وتقارير المؤسسة 📊",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('doctorClinicAssignments')
            .where('organizationId', isEqualTo: orgId)
            .snapshots(),
        builder: (context, assignSnap) {
          final assignDocs = assignSnap.data?.docs ?? [];
          final Map<String, double> clinicFeeMap = {};
          final Map<String, double> doctorFeeMap = {};

          for (var doc in assignDocs) {
            final data = doc.data() as Map<String, dynamic>;
            final fee = ((data['consultationFee'] ?? 0) as num).toDouble();
            final clinicId = data['clinicId'] as String? ?? '';
            final doctorId = data['doctorId'] as String? ?? '';
            if (fee > 0) {
              if (clinicId.isNotEmpty) clinicFeeMap[clinicId] = fee;
              if (doctorId.isNotEmpty) doctorFeeMap[doctorId] = fee;
            }
          }

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('appointments')
                .where('organizationId', isEqualTo: orgId)
                .limit(50)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return const EmptyStateWidget(
                  icon: Icons.error_outline,
                  title: "تعذر تحميل التقارير",
                  message: "حدث خطأ أثناء تحميل البيانات الماليّة للمؤسسة.",
                );
              }

              final docs = snapshot.data?.docs ?? [];
              final allApts = docs
                  .map((d) => AppointmentModel.fromJson(
                      d.data() as Map<String, dynamic>, d.id))
                  .where((a) => !a.hiddenFromOrg && a.status != 'cancelled')
                  .toList();

              final filteredApts = allApts
                  .where((a) => _isWithinPeriod(a.date, _selectedPeriod))
                  .toList();

              double resolveFee(AppointmentModel apt) {
                if (apt.consultationFee > 0) return apt.consultationFee;
                if (apt.clinicId != null && (clinicFeeMap[apt.clinicId!] ?? 0) > 0) {
                  return clinicFeeMap[apt.clinicId!]!;
                }
                if (doctorFeeMap[apt.doctorId] != null && doctorFeeMap[apt.doctorId]! > 0) {
                  return doctorFeeMap[apt.doctorId]!;
                }
                return 150.0;
              }

              // Calculate aggregated KPI metrics
              double totalRevenue = 0;
              int totalVisits = 0;
              final Map<String, double> clinicRevenues = {};
              final Map<String, int> clinicVisits = {};

              for (var apt in filteredApts) {
                if (['completed', 'confirmed', 'in_consultation', 'done', 'pending']
                    .contains(apt.status)) {
                  totalVisits++;
                  final fee = resolveFee(apt);
                  totalRevenue += fee;

                  final clinicKey = apt.clinicName ?? apt.branchName ?? 'العيادة العامة';
                  clinicRevenues[clinicKey] = (clinicRevenues[clinicKey] ?? 0) + fee;
                  clinicVisits[clinicKey] = (clinicVisits[clinicKey] ?? 0) + 1;
                }
              }

          return SingleChildScrollView(
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Period Tabs
                _buildPeriodTabs(),

                AppSpacing.hMD,

                // KPI Cards Grid
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        title: "إجمالي دخل المؤسسة",
                        value: "${totalRevenue.toStringAsFixed(0)} ج.م",
                        icon: Icons.account_balance_outlined,
                        color: Colors.teal,
                        bgColor: Colors.teal.shade50,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMetricCard(
                        title: "إجمالي الزيارات",
                        value: "$totalVisits مريض",
                        icon: Icons.groups_outlined,
                        color: AppColors.blueColor,
                        bgColor: Colors.blue.shade50,
                      ),
                    ),
                  ],
                ),

                AppSpacing.hLG,

                // Interactive Chart (Weekly or Monthly)
                _selectedPeriod == 'month'
                    ? _buildMonthlyChartCard(allApts, clinicFeeMap, doctorFeeMap)
                    : _buildWeeklyChartCard(allApts, clinicFeeMap, doctorFeeMap),

                AppSpacing.hLG,

                // Clinic & Branch Performance Breakdown
                _buildClinicBreakdownCard(clinicRevenues, clinicVisits),

                AppSpacing.hLG,

                // Recent Transactions
                _buildRecentTransactionsList(filteredApts, clinicFeeMap, doctorFeeMap),
              ],
            ),
          );
        },
      );
    },
          )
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

  Widget _buildMonthlyChartCard(
      List<AppointmentModel> apts,
      Map<String, double> clinicFeeMap,
      Map<String, double> doctorFeeMap) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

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
            double fee = apt.consultationFee;
            if (fee <= 0 && apt.clinicId != null && (clinicFeeMap[apt.clinicId!] ?? 0) > 0) {
              fee = clinicFeeMap[apt.clinicId!]!;
            }
            if (fee <= 0 && doctorFeeMap[apt.doctorId] != null && doctorFeeMap[apt.doctorId]! > 0) {
              fee = doctorFeeMap[apt.doctorId]!;
            }
            if (fee <= 0) fee = 150.0;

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
                        "أرباح وتواريخ الشهر للمؤسسة (30 يوم) 📅",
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

  Widget _buildWeeklyChartCard(
      List<AppointmentModel> apts,
      Map<String, double> clinicFeeMap,
      Map<String, double> doctorFeeMap) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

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
            double fee = apt.consultationFee;
            if (fee <= 0 && apt.clinicId != null && (clinicFeeMap[apt.clinicId!] ?? 0) > 0) {
              fee = clinicFeeMap[apt.clinicId!]!;
            }
            if (fee <= 0 && doctorFeeMap[apt.doctorId] != null && doctorFeeMap[apt.doctorId]! > 0) {
              fee = doctorFeeMap[apt.doctorId]!;
            }
            if (fee <= 0) fee = 150.0;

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
                        "أداء أرباح المؤسسة آخر 7 أيام 📈",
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

  Widget _buildClinicBreakdownCard(
      Map<String, double> clinicRevenues, Map<String, int> clinicVisits) {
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
          const Row(
            children: [
              Icon(Icons.store_outlined, color: AppColors.blueColor, size: 20),
              SizedBox(width: 8),
              Text(
                "أداء العيادات والفروع 🏥",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          if (clinicRevenues.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: Text(
                  "لا توجد بيانات عيادات مسجلة للفترة الحالية",
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ),
            )
          else
            Column(
              children: clinicRevenues.entries.map((e) {
                final visits = clinicVisits[e.key] ?? 0;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.local_hospital_outlined,
                              size: 18, color: Colors.teal),
                          const SizedBox(width: 8),
                          Text(
                            e.key,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Text(
                            "$visits كشوفات",
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            "${e.value.toStringAsFixed(0)} ج.م",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.teal,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildRecentTransactionsList(
      List<AppointmentModel> apts,
      Map<String, double> clinicFeeMap,
      Map<String, double> doctorFeeMap) {
    final validApts = apts
        .where((a) => ['completed', 'confirmed', 'in_consultation', 'done', 'pending']
            .contains(a.status))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "تحصيلات فروع المؤسسة 💳",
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
            title: "لا توجد معاملات ماليّة حالياً للمؤسسة",
            message: "ستظهر جميع تحصيلات عيادات وفروع المؤسسة هنا أوتوماتيكياً.",
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: validApts.length,
            itemBuilder: (context, i) {
              final apt = validApts[i];
              double fee = apt.consultationFee;
              if (fee <= 0 && apt.clinicId != null && (clinicFeeMap[apt.clinicId!] ?? 0) > 0) {
                fee = clinicFeeMap[apt.clinicId!]!;
              }
              if (fee <= 0 && doctorFeeMap[apt.doctorId] != null && doctorFeeMap[apt.doctorId]! > 0) {
                fee = doctorFeeMap[apt.doctorId]!;
              }
              if (fee <= 0) fee = 150.0;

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
                      child: const Icon(Icons.person_outline,
                          color: Colors.teal, size: 20),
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
                            "د. ${apt.doctorName} • ${apt.clinicName ?? apt.branchName ?? 'الفرع الرئيسي'}",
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
                          padding:
                              const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
                      icon: const Icon(Icons.delete_outline,
                          color: Colors.red, size: 18),
                      onPressed: () {
                        DialogUtils.showDeleteConfirm(
                          context: context,
                          message:
                              "مسح هذه المعاملة \"${apt.patientName}\" من تقرير المؤسسة المالي؟",
                          onConfirm: () {
                            context
                                .read<AppointmentCubit>()
                                .hideAppointmentFromOrganization(apt.id);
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
}
