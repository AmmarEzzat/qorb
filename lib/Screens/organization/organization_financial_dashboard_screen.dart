import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/appoinment_format.dart';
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
  /// الدخل = الكشوفات اللي خلصت بنجاح بس (completed).
  /// الملغي والغايب والمنتظر مش بيدخلوا في الحساب خالص، والاستعلام نفسه
  /// بيجيب completed بس.
  static const int _windowDays = 30;

  String _period = 'week'; // 'today' | 'week' | 'month'

  // ───────────────────────── Helpers ─────────────────────────
  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  /// فرق الأيام بالـ UTC عشان التوقيت الصيفي ميبوّظش الحساب.
  int _daysAgo(DateTime d) {
    final t = _today;
    return DateTime.utc(t.year, t.month, t.day)
        .difference(DateTime.utc(d.year, d.month, d.day))
        .inDays;
  }

  int get _periodDays => _period == 'today' ? 1 : (_period == 'week' ? 7 : 30);

  bool _inPeriod(String dateStr) {
    final d = DateTime.tryParse(dateStr);
    if (d == null) return false;
    final ago = _daysAgo(d);
    return ago >= 0 && ago < _periodDays;
  }

  String _dateStr(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _arDay(DateTime d) {
    const days = [
      'الاثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد',
    ];
    return days[d.weekday - 1];
  }

  /// السعر المسجّل في الحجز، وإلا سعر الدكتور/العيادة عند المؤسسة. مفيش رقم مخترَع.
  double _feeOf(
      AppointmentModel apt,
      Map<String, double> clinicFee,
      Map<String, double> doctorFee,
      ) {
    if (apt.consultationFee > 0) return apt.consultationFee;
    final c = apt.clinicId == null ? null : clinicFee[apt.clinicId!];
    if (c != null && c > 0) return c;
    final d = doctorFee[apt.doctorId];
    if (d != null && d > 0) return d;
    return 0;
  }

  AppBar _buildAppBar(String title) {
    final deepBlue = Color.lerp(AppColors.blueColor, Colors.black, 0.24)!;
    return AppBar(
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
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 18.5,
        ),
      ),
    );
  }

  // ───────────────────────── Build ─────────────────────────
  @override
  Widget build(BuildContext context) {
    final orgId = context.watch<AuthCubit>().currentUser?.organizationId ??
        context.watch<OrganizationCubit>().myOrganization?.id;

    if (orgId == null || orgId.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF4F7FB),
        appBar: _buildAppBar("لوحة أرباح المؤسسة"),
        body: const EmptyStateWidget(
          icon: Icons.domain_disabled_outlined,
          title: "غير مرتبط بمؤسسة طبية",
          message:
          "حسابك غير مرتبط بمؤسسة طبية حالياً لمتابعة تقاريرها المالية.",
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: _buildAppBar("لوحة أرباح وتقارير المؤسسة"),
      body: StreamBuilder<QuerySnapshot>(
        // أسعار الدكاترة/العيادات الحالية (احتياطي للحجوزات القديمة من غير سعر)
        stream: FirebaseFirestore.instance
            .collection('doctorClinicAssignments')
            .where('organizationId', isEqualTo: orgId)
            .snapshots(),
        builder: (context, assignSnap) {
          final clinicFee = <String, double>{};
          final doctorFee = <String, double>{};
          for (final doc in assignSnap.data?.docs ?? const []) {
            final data = doc.data() as Map<String, dynamic>;
            final fee = ((data['consultationFee'] ?? 0) as num).toDouble();
            if (fee <= 0) continue;
            final clinicId = (data['clinicId'] ?? '').toString();
            final doctorId = (data['doctorId'] ?? '').toString();
            if (clinicId.isNotEmpty) clinicFee[clinicId] = fee;
            if (doctorId.isNotEmpty) doctorFee[doctorId] = fee;
          }

          final since = _today.subtract(const Duration(days: _windowDays - 1));

          return StreamBuilder<QuerySnapshot>(
            // كشوفات منتهية في آخر 30 يوم بس.
            // ⚠️ محتاج composite index: organizationId + status + date.
            // أول مرة هيطلع في الـ console لينك إنشاء الـ index، اضغط عليه مرة واحدة.
            stream: FirebaseFirestore.instance
                .collection('appointments')
                .where('organizationId', isEqualTo: orgId)
                .where('status', isEqualTo: 'completed')
                .where('date', isGreaterThanOrEqualTo: _dateStr(since))
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return const EmptyStateWidget(
                  icon: Icons.error_outline,
                  title: "تعذر تحميل التقارير",
                  message:
                  "لو ده أول تشغيل، اعمل الـ index اللي في رسالة الـ console وجرب تاني.",
                );
              }

              final paidAll = (snapshot.data?.docs ?? const [])
                  .map((d) => AppointmentModel.fromJson(
                  d.data() as Map<String, dynamic>, d.id))
                  .where((a) => !a.hiddenFromOrg)
                  .toList();

              final paid = paidAll.where((a) => _inPeriod(a.date)).toList();

              var revenue = 0.0;
              final clinicRevenue = <String, double>{};
              final clinicVisits = <String, int>{};
              for (final a in paid) {
                final fee = _feeOf(a, clinicFee, doctorFee);
                revenue += fee;
                final key = (a.clinicName ?? a.branchName ?? 'العيادة العامة');
                clinicRevenue[key] = (clinicRevenue[key] ?? 0) + fee;
                clinicVisits[key] = (clinicVisits[key] ?? 0) + 1;
              }

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _periodTabs(),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _metricCard(
                            title: "إجمالي دخل المؤسسة",
                            value: "${revenue.toStringAsFixed(0)} ج.م",
                            icon: Icons.account_balance_outlined,
                            color: Colors.teal,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _metricCard(
                            title: "كشوفات منتهية",
                            value: "${paid.length} مريض",
                            icon: Icons.task_alt_rounded,
                            color: AppColors.blueColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _note(
                      "الدخل بيتحسب للكشوفات اللي خلصت بنجاح بس. الحجوزات "
                          "الملغية أو اللي المريض ماجاش فيها مش داخلة.",
                    ),
                    const SizedBox(height: 16),
                    _chartCard(paidAll, clinicFee, doctorFee),
                    const SizedBox(height: 16),
                    _clinicBreakdown(clinicRevenue, clinicVisits),
                    const SizedBox(height: 16),
                    _transactions(paid, clinicFee, doctorFee),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  // ───────────────────────── Widgets ─────────────────────────
  Widget _periodTabs() {
    Widget item(String key, String label) {
      final selected = _period == key;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _period = key),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.blueColor : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.grey.shade700,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ),
      );
    }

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
          item('today', "اليوم"),
          item('week', "آخر 7 أيام"),
          item('month', "آخر 30 يوم"),
        ],
      ),
    );
  }

  Widget _metricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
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
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _note(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.blueColor.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.blueColor.withValues(alpha: 0.16)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: AppColors.blueColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Color(0xFF1E3A8A),
                fontSize: 12,
                height: 1.45,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// رسم واحد للأسبوع والشهر (كان فيه نسختين مكررتين).
  Widget _chartCard(
      List<AppointmentModel> paidAll,
      Map<String, double> clinicFee,
      Map<String, double> doctorFee,
      ) {
    final isMonth = _period == 'month';
    final days = isMonth ? 30 : 7;
    final today = _today;

    final revenue = List<double>.filled(days, 0);
    final visits = List<int>.filled(days, 0);
    final dates = List.generate(
        days, (i) => today.subtract(Duration(days: days - 1 - i)));

    for (final a in paidAll) {
      final d = DateTime.tryParse(a.date);
      if (d == null) continue;
      final ago = _daysAgo(d);
      if (ago < 0 || ago >= days) continue;
      final idx = days - 1 - ago;
      revenue[idx] += _feeOf(a, clinicFee, doctorFee);
      visits[idx] += 1;
    }

    var maxRevenue = 100.0;
    for (final r in revenue) {
      if (r > maxRevenue) maxRevenue = r;
    }

    final color = isMonth ? const Color(0xFF4F46E5) : Colors.teal;

    final bars = List.generate(days, (i) {
      final rev = revenue[i];
      final factor = (rev / maxRevenue).clamp(0.08, 1.0);
      final label = isMonth
          ? '${dates[i].day.toString().padLeft(2, '0')}/${dates[i].month.toString().padLeft(2, '0')}'
          : _arDay(dates[i]);

      return Padding(
        padding: EdgeInsets.symmetric(horizontal: isMonth ? 4 : 0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              rev > 0 ? rev.toStringAsFixed(0) : '',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: isMonth ? 26 : 24,
              height: 100 * factor,
              decoration: BoxDecoration(
                color: rev > 0 ? color : const Color(0xFFE2E8F0),
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(8)),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: rev > 0
                    ? color.withValues(alpha: 0.1)
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: isMonth ? 10 : 10.5,
                  color: rev > 0 ? color : Colors.grey.shade700,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${visits[i]} كشف',
              style: TextStyle(fontSize: 9, color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    });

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
                  isMonth
                      ? Icons.calendar_month_outlined
                      : Icons.bar_chart_rounded,
                  color: AppColors.blueColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isMonth
                      ? "دخل المؤسسة آخر 30 يوم"
                      : "دخل المؤسسة آخر 7 أيام",
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24, color: Color(0xFFF1F5F9)),
          SizedBox(
            height: 175,
            child: isMonth
                ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: bars,
              ),
            )
                : Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: bars,
            ),
          ),
        ],
      ),
    );
  }

  Widget _clinicBreakdown(
      Map<String, double> revenues, Map<String, int> visits) {
    final entries = revenues.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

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
                  color: AppColors.blueColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.store_outlined,
                    color: AppColors.blueColor, size: 19),
              ),
              const SizedBox(width: 10),
              const Text(
                "أداء العيادات والفروع",
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const Divider(height: 22, color: Color(0xFFF1F5F9)),
          if (entries.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: Text(
                  "لا توجد كشوفات منتهية في الفترة دي",
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ),
            )
          else
            for (final e in entries)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE8EEF5)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.local_hospital_outlined,
                        size: 18, color: Colors.teal),
                    const SizedBox(width: 8),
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
                      "${visits[e.key] ?? 0} كشف",
                      style:
                      TextStyle(color: Colors.grey.shade600, fontSize: 12),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      "${e.value.toStringAsFixed(0)} ج.م",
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

  Widget _transactions(
      List<AppointmentModel> paid,
      Map<String, double> clinicFee,
      Map<String, double> doctorFee,
      ) {
    final sorted = [...paid]..sort((a, b) {
      final c = b.date.compareTo(a.date);
      return c != 0 ? c : b.time.compareTo(a.time);
    });
    const maxShown = 50;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "تحصيلات فروع المؤسسة",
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
                "${sorted.length} كشف",
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (sorted.isEmpty)
          const EmptyStateWidget(
            icon: Icons.receipt_long_outlined,
            title: "لا توجد كشوفات منتهية في الفترة دي",
            message: "الدخل بيتسجل أول ما الدكتور ينهي الكشف.",
          )
        else
          for (final apt in sorted.take(maxShown))
            _tile(apt, clinicFee, doctorFee),
        if (sorted.length > maxShown)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'عرض أحدث $maxShown من ${sorted.length}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _tile(
      AppointmentModel apt,
      Map<String, double> clinicFee,
      Map<String, double> doctorFee,
      ) {
    final fee = _feeOf(apt, clinicFee, doctorFee);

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
            child: const Icon(Icons.person_outline_rounded,
                color: Colors.teal, size: 21),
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
                const SizedBox(height: 2),
                Text(
                  "د. ${apt.doctorName} • ${apt.clinicName ?? apt.branchName ?? 'الفرع الرئيسي'}\n"
                      "${formatDateAr(apt.date)} • ${formatTimeAr(apt.time)}",
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          Text(
            fee > 0 ? "${fee.toStringAsFixed(0)} ج.م" : "السعر غير محدد",
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: fee > 0 ? 14.5 : 11.5,
              color: fee > 0 ? Colors.teal : Colors.grey,
            ),
          ),
          const SizedBox(width: 8),
          // إخفاء من التقرير فقط (مش حذف الحجز)
          IconButton(
            tooltip: 'إخفاء من التقرير',
            padding: const EdgeInsets.all(6),
            constraints: const BoxConstraints(),
            style: IconButton.styleFrom(
              backgroundColor: Colors.grey.withValues(alpha: 0.1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.visibility_off_outlined,
                color: Colors.grey, size: 18),
            onPressed: () {
              DialogUtils.showDeleteConfirm(
                context: context,
                message: "إخفاء كشف \"${apt.patientName}\" من تقرير المؤسسة؟ "
                    "الحجز نفسه هيفضل موجود عند الدكتور والمريض.",
                onConfirm: () => context
                    .read<AppointmentCubit>()
                    .hideAppointmentFromOrganization(apt.id),
              );
            },
          ),
        ],
      ),
    );
  }
}
