import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_appointment_screen.dart';
import 'package:shafy/Screens/assistant/terminated_screen.dart';
import 'package:shafy/features/assistant/view_model/assistant_cupit.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/widget/once_stream_builder.dart';

import '../../features/appointments/view_model/appointments_cupit.dart';
import '../../features/auth/login/login_screen.dart';
import '../../features/view_model/auth_cubit.dart';
import '../../utils/Colors.dart';
import 'today_queue_screen.dart';

class AssistantHomeScreen extends StatefulWidget {
  static const String route = "AssistantHomeScreen";
  const AssistantHomeScreen({super.key});

  @override
  State<AssistantHomeScreen> createState() => _AssistantHomeScreenState();
}

class _AssistantHomeScreenState extends State<AssistantHomeScreen> {
  String? _syncedForDoctorId;
  final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  final Map<String, Stream<QuerySnapshot>> _queueStreams = {};

  Stream<QuerySnapshot> _todayQueueStream(String doctorId) {
    return _queueStreams.putIfAbsent(
      '${doctorId}_$_today',
      () => FirebaseFirestore.instance
          .collection('queue')
          .where('doctorId', isEqualTo: doctorId)
          .where('date', isEqualTo: _today)
          .snapshots()
          .asBroadcastStream(),
    );
  }

  bool _inScope(QueryDocumentSnapshot d, List<String> scope) {
    if (scope.isEmpty) return true;
    final m = d.data() as Map<String, dynamic>;
    return scope.contains(m['clinicId']);
  }

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'AssistantHomeScreen',
      screenClass: 'AssistantHomeScreen',
    );
    context.read<AuthCubit>().getCurrentUser();
  }

  void _ensureQueueSynced(String doctorId) {
    if (doctorId.isEmpty || _syncedForDoctorId == doctorId) return;
    _syncedForDoctorId = doctorId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AssistantCubit>().syncTodayAppointmentsToQueue(doctorId);
    });
  }

  String get _today {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text("تسجيل الخروج"),
        content: const Text("هل تريد تسجيل الخروج؟"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("إلغاء"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("خروج", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await context.read<AuthCubit>().logout();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          LoginScreen.route,
          (r) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // ← StreamBuilder بيسمع لأي تغيير في بيانات الأسيستنت
    return OnceStreamBuilder<DocumentSnapshot>(
      identity: _uid,
      createStream: () =>
          FirebaseFirestore.instance.collection('users').doc(_uid).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final data = snapshot.data?.data() as Map<String, dynamic>?;

        final role = (data?['role'] ?? '').toString().trim();
        final doctorId = (data?['linkedDoctorId'] ?? '').toString();
        final doctorName = (data?['linkedDoctorName'] ?? '').toString();
        final assistantName = (data?['name'] ?? 'أسيستنت').toString();

        // ← لو الدكتور شاله → روح Terminated فوراً
        if (role == 'terminated' || role == '') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              Navigator.pushNamedAndRemoveUntil(
                context,
                TerminatedScreen.route,
                (r) => false,
              );
            }
          });
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // ← الصلاحيات بتيجي real-time من Firestore
        final permissions = Map<String, dynamic>.from(
          data?['permissions'] ?? {},
        );

        final canViewAppointments = permissions['viewAppointments'] == true;
        final canManageAppointments =
            permissions['manageAppointments'] == true;
        final canManageQueue = permissions['manageWaitingList'] == true;

        final clinicScope = List<String>.from(
          data?['assignedClinicIds'] ?? const [],
        );

        if (doctorId.isNotEmpty) {
          _ensureQueueSynced(doctorId);
        }

        final l10n = AppLocalizations.of(context)!;
        final topPad = MediaQuery.of(context).padding.top;
        final bottomPad = MediaQuery.of(context).padding.bottom;
        const tealLight = Color(0xFF0D9488);
        const tealDark = Color(0xFF0F766E);
        final headerHeight = topPad + 216.0;

        return Scaffold(
          backgroundColor: const Color(0xFFF4F7FB),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ━━━ Header + Floating Today Summary Card ━━━
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      height: headerHeight,
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [tealLight, tealDark],
                        ),
                        borderRadius: BorderRadius.vertical(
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
                                size: 155,
                                color: Colors.white.withValues(alpha: 0.08),
                              ),
                            ),
                            Positioned(
                              bottom: -35,
                              left: -40,
                              child: _DecorCircle(
                                size: 135,
                                color: Colors.white.withValues(alpha: 0.06),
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

                            // Top Bar: Brand pill + Logout
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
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
                                            color: tealDark,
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
                                Tooltip(
                                  message: "تسجيل الخروج",
                                  child: Material(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    shape: const CircleBorder(),
                                    child: InkWell(
                                      onTap: _logout,
                                      customBorder: const CircleBorder(),
                                      child: Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.25),
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.logout_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 18),

                            // Assistant Greeting Row
                            Row(
                              children: [
                                Container(
                                  width: 54,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(18),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.14),
                                        blurRadius: 14,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.support_agent_rounded,
                                    color: tealDark,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "مرحباً، $assistantName",
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 20,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.16),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.24),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.medical_services_outlined,
                                              color: Colors.white,
                                              size: 13,
                                            ),
                                            const SizedBox(width: 5),
                                            Flexible(
                                              child: Text(
                                                "أسيستنت د. $doctorName",
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 22),

                            // ━━━ ملخص اليوم العائم ━━━
                            if (canViewAppointments ||
                                canManageQueue ||
                                canManageAppointments)
                              _todaySummaryCard(doctorId, clinicScope),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // ━━━ المحتوى الرئيسي ━━━
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ← لو مفيش صلاحيات خالص
                      if (!canViewAppointments &&
                          !canManageQueue &&
                          !canManageAppointments)
                        _noPermissionsWidget()
                      else ...[
                        const Padding(
                          padding: EdgeInsetsDirectional.only(
                            start: 2,
                            bottom: 10,
                          ),
                          child: Text(
                            "الإجراءات المتاحة",
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),

                        // Queue Card
                        if (canManageQueue) ...[
                          _actionCard(
                            icon: Icons.queue_rounded,
                            title: "قائمة الانتظار اليوم",
                            subtitle: "إدارة مرضى اليوم",
                            color: tealDark,
                            badge: _queueBadge(doctorId, clinicScope),
                            onTap: () => Navigator.pushNamed(
                              context,
                              TodayQueueScreen.route,
                              arguments: doctorId,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],

                        // Appointments Card
                        if (canViewAppointments) ...[
                          _actionCard(
                            icon: Icons.calendar_month_rounded,
                            title: "المواعيد",
                            subtitle: canManageAppointments
                                ? "عرض وإدارة الحجوزات"
                                : "عرض الحجوزات فقط",
                            color: AppColors.blueColor,
                            onTap: () {
                              context
                                  .read<AppointmentCubit>()
                                  .getDoctorAppointmentsForAssistant(doctorId);
                              Navigator.pushNamed(
                                context,
                                DoctorAppointmentsScreen.route,
                                arguments: {
                                  'doctorId': doctorId,
                                  'canManage': canManageAppointments,
                                },
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                        ],

                        // ← عرض الصلاحيات الحالية
                        _permissionsCard(
                          canViewAppointments,
                          canManageAppointments,
                          canManageQueue,
                        ),
                      ],
                    ],
                  ),
                ),

                SizedBox(height: bottomPad + AppSizes.h(3)),
              ],
            ),
          ),
        );
      },
    );
  }

  // ← كارد بيعرض الصلاحيات الحالية للأسيستنت
  Widget _permissionsCard(bool viewApt, bool manageApt, bool manageQueue) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8EEF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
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
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  color: Color(0xFF0F766E),
                  size: 18,
                ),
              ),
              const SizedBox(width: 9),
              const Text(
                "صلاحياتي الحالية",
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _permRow("عرض المواعيد", viewApt),
          _permRow("إدارة المواعيد", manageApt),
          _permRow("إدارة قائمة الانتظار", manageQueue, isLast: true),
        ],
      ),
    );
  }

  Widget _permRow(String label, bool enabled, {bool isLast = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: Row(
        children: [
          Icon(
            enabled ? Icons.check_circle_rounded : Icons.cancel_rounded,
            size: 20,
            color: enabled ? AppColors.greenColor : Colors.red.shade300,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: enabled ? FontWeight.w700 : FontWeight.w500,
                color: enabled
                    ? const Color(0xFF1E293B)
                    : const Color(0xFF94A3B8),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: enabled
                  ? AppColors.greenColor.withValues(alpha: 0.10)
                  : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              enabled ? "مفعّلة" : "غير مفعّلة",
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: enabled
                    ? AppColors.greenColor
                    : const Color(0xFF64748B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _queueBadge(String doctorId, List<String> scope) {
    return OnceStreamBuilder<QuerySnapshot>(
      identity: 'queue_badge_${doctorId}_${_today}_${scope.join(",")}',
      createStream: () => _todayQueueStream(doctorId),
      builder: (_, snap) {
        final count = snap.data?.docs
                .where((d) => d['status'] == 'waiting' && _inScope(d, scope))
                .length ??
            0;
        if (count == 0) return const SizedBox.shrink();
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.redColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        );
      },
    );
  }

  Widget _noPermissionsWidget() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE8EEF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lock_outline_rounded,
              size: 36,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            "لا توجد صلاحيات مفعّلة",
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            "تواصل مع الطبيب لتفعيل الصلاحيات المطلوبة لمتابعة العمل",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    Widget? badge,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE8EEF5)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (badge != null) ...[
                badge,
                const SizedBox(width: 8),
              ],
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  color: Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Color(0xFF64748B),
                  size: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _todaySummaryCard(String doctorId, List<String> scope) {
    return OnceStreamBuilder<QuerySnapshot>(
      identity: 'queue_summary_${doctorId}_${_today}_${scope.join(",")}',
      createStream: () => _todayQueueStream(doctorId),
      builder: (context, snapshot) {
        final docs = (snapshot.data?.docs ?? [])
            .where((d) => _inScope(d, scope))
            .toList();
        final waiting = docs.where((d) => d['status'] == 'waiting').length;
        final inConsult =
            docs.where((d) => d['status'] == 'in_consultation').length;
        final done = docs.where((d) => d['status'] == 'done').length;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "ملخص اليوم",
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _today,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _summaryItem(
                      "انتظار",
                      waiting,
                      Colors.orange.shade700,
                      Icons.access_time_rounded,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _summaryItem(
                      "يُكشف",
                      inConsult,
                      AppColors.blueColor,
                      Icons.medical_services_outlined,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _summaryItem(
                      "انتهى",
                      done,
                      AppColors.greenColor,
                      Icons.check_circle_outline_rounded,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _summaryItem(
                      "الكل",
                      docs.length,
                      const Color(0xFF0F766E),
                      Icons.people_outline_rounded,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _summaryItem(String label, int count, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(height: 5),
          Text(
            '$count',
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
            style: const TextStyle(
              color: Color(0xFF475569),
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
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
