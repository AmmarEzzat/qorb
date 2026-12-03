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
      'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد',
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

  // ───────────────────────── Build ─────────────────────────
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
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: AppColors.blueColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        title: const Text(
          "لوحة أرباح وتقارير المؤسسة 📊",
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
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
                padding: const EdgeInsets.all(16),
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
                    const SizedBox(height: 10),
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
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.grey.shade700,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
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
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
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
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(value,
              style: TextStyle(
                  fontSize: 19, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Widget _note(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blueGrey.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 18, color: Colors.blueGrey.shade600),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: TextStyle(
                    color: Colors.blueGrey.shade700, fontSize: 12.5, height: 1.4)),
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

    final color = isMonth ? Colors.indigo.shade600 : Colors.teal;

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
            Text(rev > 0 ? rev.toStringAsFixed(0) : '',
                style: TextStyle(
                    fontSize: 9, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: isMonth ? 26 : 22,
              height: 100 * factor,
              decoration: BoxDecoration(
                color: rev > 0 ? color : Colors.grey.shade300,
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(6)),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: rev > 0
                    ? color.withValues(alpha: 0.1)
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(label,
                  style: TextStyle(
                      fontSize: isMonth ? 10 : 11,
                      color: rev > 0 ? color : Colors.grey.shade700,
                      fontWeight: FontWeight.bold)),
            ),
            Text('${visits[i]} كشف',
                style: TextStyle(fontSize: 9, color: Colors.grey.shade600)),
          ],
        ),
      );
    });

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(isMonth ? Icons.calendar_month_outlined : Icons.bar_chart,
                  color: AppColors.blueColor, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isMonth
                      ? "دخل المؤسسة آخر 30 يوم 📅"
                      : "دخل المؤسسة آخر 7 أيام 📈",
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          SizedBox(
            height: 175,
            child: isMonth
                ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: bars),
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.store_outlined, color: AppColors.blueColor, size: 20),
              const SizedBox(width: 8),
              const Text("أداء العيادات والفروع 🏥",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ],
          ),
          const Divider(height: 20),
          if (entries.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: Text("لا توجد كشوفات منتهية في الفترة دي",
                    style: TextStyle(color: Colors.grey, fontSize: 13)),
              ),
            )
          else
            for (final e in entries)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.local_hospital_outlined,
                        size: 18, color: Colors.teal),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(e.key,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                    Text("${visits[e.key] ?? 0} كشف",
                        style: TextStyle(
                            color: Colors.grey.shade600, fontSize: 12)),
                    const SizedBox(width: 12),
                    Text("${e.value.toStringAsFixed(0)} ج.م",
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.teal,
                            fontSize: 13)),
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
            const Text("تحصيلات فروع المؤسسة 💳",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            Text("${sorted.length} كشف",
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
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
          for (final apt in sorted.take(maxShown)) _tile(apt, clinicFee, doctorFee),
        if (sorted.length > maxShown)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('عرض أحدث $maxShown من ${sorted.length}',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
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
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.teal.shade50,
            child:
            const Icon(Icons.person_outline, color: Colors.teal, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(apt.patientName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14)),
                Text(
                  "د. ${apt.doctorName} • ${apt.clinicName ?? apt.branchName ?? 'الفرع الرئيسي'}\n"
                      "${formatDateAr(apt.date)} • ${formatTimeAr(apt.time)}",
                  style: TextStyle(
                      color: Colors.grey.shade600, fontSize: 11, height: 1.4),
                ),
              ],
            ),
          ),
          Text(
            fee > 0 ? "${fee.toStringAsFixed(0)} ج.م" : "السعر غير محدد",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: fee > 0 ? 14 : 11.5,
              color: fee > 0 ? Colors.teal : Colors.grey,
            ),
          ),
          const SizedBox(width: 6),
          // إخفاء من التقرير فقط (مش حذف الحجز)
          IconButton(
            tooltip: 'إخفاء من التقرير',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            icon: const Icon(Icons.visibility_off_outlined,
                color: Colors.grey, size: 18),
            onPressed: () {
              DialogUtils.showDeleteConfirm(
                context: context,
                message:
                "إخفاء كشف \"${apt.patientName}\" من تقرير المؤسسة؟ "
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