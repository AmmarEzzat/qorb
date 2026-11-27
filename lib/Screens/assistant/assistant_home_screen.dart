import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_appointment_screen.dart';
import 'package:shafy/Screens/assistant/terminated_screen.dart';
import 'package:shafy/features/assistant/view_model/assistant_cupit.dart';
import 'package:shafy/widget/once_stream_builder.dart';
import '../../features/appointments/view_model/appointments_cupit.dart';
import '../../features/auth/login/login_screen.dart';
import '../../features/view_model/auth_cubit.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import '../../utils/Colors.dart';
import '../../utils/app_Styles.dart';
import 'today_queue_screen.dart';

class AssistantHomeScreen extends StatefulWidget {
  static const String route = "AssistantHomeScreen";
  const AssistantHomeScreen({super.key});

  @override
  State<AssistantHomeScreen> createState() =>
      _AssistantHomeScreenState();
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
      context.read<AssistantCubit>()
          .syncTodayAppointmentsToQueue(doctorId);
    });
  }

  String get _today {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString()
        .padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("تسجيل الخروج"),
        content: Text("هل تريد تسجيل الخروج؟"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text("إلغاء")),
          ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(context, true),
              child: Text("خروج",
                  style: TextStyle(color: Colors.white))),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await context.read<AuthCubit>().logout();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
            context, LoginScreen.route, (r) => false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // ← StreamBuilder بيسمع لأي تغيير في بيانات الأسيستنت
    return OnceStreamBuilder<DocumentSnapshot>(
      identity: _uid,
      createStream: () => FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        final data = snapshot.data?.data()
        as Map<String, dynamic>?;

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
                      (r) => false);
            }
          });
          return Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        // ← الصلاحيات بتيجي real-time من Firestore
        final permissions = Map<String, dynamic>.from(
            data?['permissions'] ?? {});

        final canViewAppointments =
            permissions['viewAppointments'] == true;
        final canManageAppointments =
            permissions['manageAppointments'] == true;
        final canManageQueue =
            permissions['manageWaitingList'] == true;

        final clinicScope =
            List<String>.from(data?['assignedClinicIds'] ?? const []);

        if (doctorId.isNotEmpty) {
          _ensureQueueSynced(doctorId);
        }

        return SafeArea(
          child: Scaffold(
            backgroundColor: Colors.grey.shade100,
            body: Column(
              children: [
                // Header
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.fromLTRB(AppSizes.spaceXL, AppSizes.spaceXL, AppSizes.spaceXL, AppSizes.spaceXX),
                  decoration: BoxDecoration(
                    color: Colors.teal,
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(AppSizes.radiusXXL),
                      bottomRight: Radius.circular(AppSizes.radiusXXL),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text("مرحباً،",
                                style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: AppSizes.md)),
                            Text(assistantName,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: AppSizes.xl2,
                                  fontWeight: FontWeight.bold,
                                )),
                            AppSpacing.hXS,
                            Text(
                                "أسيستنت د. $doctorName",
                                style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: AppSizes.md)),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _logout,
                        icon: Icon(Icons.logout,
                            color: Colors.white70, size: AppSizes.iconMD),
                        tooltip: "تسجيل الخروج",
                      ),
                    ],
                  ),
                ),

                AppSpacing.hXL,

                Expanded(
                  child: SingleChildScrollView(
                    padding: AppSpacing.screenPadding,
                    child: Column(
                      children: [
                        // ← لو مفيش صلاحيات خالص
                        if (!canViewAppointments &&
                            !canManageQueue &&
                            !canManageAppointments)
                          _noPermissionsWidget()
                        else ...[

                          // Queue Card
                          if (canManageQueue) ...[
                            _actionCard(
                              icon: Icons.queue_outlined,
                              title: "قائمة الانتظار اليوم",
                              subtitle: "إدارة مرضى اليوم",
                              color: Colors.teal,
                              badge: _queueBadge(doctorId, clinicScope),
                              onTap: () => Navigator.pushNamed(
                                  context,
                                  TodayQueueScreen.route,
                                  arguments: doctorId),
                            ),
                            AppSpacing.hMD,
                          ],

                          // Appointments Card
                          if (canViewAppointments) ...[
                            _actionCard(
                              icon: Icons.calendar_today_outlined,
                              title: "المواعيد",
                              subtitle: canManageAppointments
                                  ? "عرض وإدارة الحجوزات"
                                  : "عرض الحجوزات فقط",
                              color: AppColors.blueColor,
                              onTap: () {
                                context.read<AppointmentCubit>()
                                    .getDoctorAppointmentsForAssistant(doctorId);
                                Navigator.pushNamed(
                                    context,
                                    DoctorAppointmentsScreen.route,
                                    arguments: {
                                      'doctorId': doctorId,
                                      'canManage': canManageAppointments, // ← مهم
                                    });
                              },
                            ),
                            AppSpacing.hMD,
                          ],

                          // Today Summary
                          _todaySummaryCard(doctorId, clinicScope),

                          AppSpacing.hMD,

                          // ← عرض الصلاحيات الحالية
                          _permissionsCard(
                            canViewAppointments,
                            canManageAppointments,
                            canManageQueue,
                          ),
                        ],

                        AppSpacing.hXL,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ← كارد بيعرض الصلاحيات الحالية للأسيستنت
  Widget _permissionsCard(
      bool viewApt, bool manageApt, bool manageQueue) {
    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("صلاحياتي الحالية",
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: AppSizes.md)),
          AppSpacing.hMD,
          _permRow("عرض المواعيد", viewApt),
          _permRow("إدارة المواعيد", manageApt),
          _permRow("إدارة قائمة الانتظار", manageQueue),
        ],
      ),
    );
  }

  Widget _permRow(String label, bool enabled) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppSizes.spaceSM),
      child: Row(
        children: [
          Icon(
            enabled ? Icons.check_circle : Icons.cancel,
            size: AppSizes.iconSM,
            color: enabled ? Colors.green : Colors.red.shade300,
          ),
          AppSpacing.wSM,
          Text(label,
              style: TextStyle(
                fontSize: AppSizes.md,
                color: enabled ? Colors.black87 : Colors.grey,
              )),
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
            .length ?? 0;
        if (count == 0) return SizedBox();
        return Container(
          padding: EdgeInsets.symmetric(
              horizontal: AppSizes.spaceSM, vertical: 2),
          decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
          child: Text('$count',
              style: TextStyle(
                color: Colors.white,
                fontSize: AppSizes.xs,
                fontWeight: FontWeight.bold,
              )),
        );
      },
    );
  }

  Widget _noPermissionsWidget() {
    return Container(
      padding: EdgeInsets.all(AppSizes.spaceXXL),
      child: Column(
        children: [
          Icon(Icons.lock_outline,
              size: 60, color: Colors.grey.shade300),
          AppSpacing.hLG,
          Text("لا توجد صلاحيات مفعّلة",
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: AppSizes.lg)),
          AppSpacing.hSM,
          Text(
              "تواصل مع الطبيب لتفعيل الصلاحيات",
              style: TextStyle(color: Colors.grey, fontSize: AppSizes.md)),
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: AppSpacing.cardPadding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppSizes.radiusLG),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8, offset: Offset(0, 2)),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: AppSpacing.cardPaddingSM,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppSizes.radiusMD),
              ),
              child: Icon(icon, color: color, size: AppSizes.iconLG),
            ),
            AppSpacing.wLG,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: AppSizes.lg)),
                  Text(subtitle,
                      style: TextStyle(
                          color: Colors.grey, fontSize: AppSizes.sm)),
                ],
              ),
            ),
            if (badge != null) badge,
            AppSpacing.wSM,
            Icon(Icons.arrow_forward_ios,
                color: Colors.grey, size: AppSizes.sm),
          ],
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
        final waiting = docs
            .where((d) => d['status'] == 'waiting').length;
        final inConsult = docs
            .where((d) => d['status'] == 'in_consultation').length;
        final done = docs
            .where((d) => d['status'] == 'done').length;

        return Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppSizes.radiusLG),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("ملخص اليوم",
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: AppSizes.lg)),
                  Text(_today,
                      style: TextStyle(
                          color: Colors.grey, fontSize: AppSizes.xs)),
                ],
              ),
              AppSpacing.hLG,
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _summaryItem("انتظار", waiting,
                      Colors.orange, Icons.access_time),
                  _summaryItem("يُكشف", inConsult,
                      AppColors.blueColor,
                      Icons.medical_services_outlined),
                  _summaryItem("انتهى", done,
                      Colors.green, Icons.check_circle_outline),
                  _summaryItem("الكل", docs.length,
                      Colors.teal, Icons.people_outline),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _summaryItem(
      String label, int count, Color color, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: color, size: AppSizes.iconMD),
        AppSpacing.hXS,
        Text('$count',
            style: TextStyle(
              fontSize: AppSizes.xl2,
              fontWeight: FontWeight.bold,
              color: color,
            )),
        Text(label,
            style: TextStyle(color: Colors.grey, fontSize: AppSizes.xs)),
      ],
    );
  }
}
