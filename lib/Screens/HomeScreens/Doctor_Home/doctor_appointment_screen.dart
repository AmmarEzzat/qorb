import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/appointments/widgets/pre_exam_summary_card.dart';
import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/clinics/model/doctor_clinic_model.dart';
import 'package:shafy/features/clinics/view_model/clinics_cubit.dart'
    show fetchDoctorClinics, fetchMyClinicScope;
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/appoinment_format.dart';

import '../../../WritePrescription/WritePrescriptionScreen.dart';

class DoctorAppointmentsScreen extends StatefulWidget {
  static const String route = "DoctorAppointmentsScreen";
  const DoctorAppointmentsScreen({super.key});

  @override
  State<DoctorAppointmentsScreen> createState() =>
      _DoctorAppointmentsScreenState();
}

class _DoctorAppointmentsScreenState extends State<DoctorAppointmentsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _canManage = true;
  String? _doctorId; // null = الدكتور نفسه، غير كده = أسيستنت
  bool _initialized = false;
  List<AppointmentModel> _lastAppointments = [];

  // عيادات الدكتور + نطاق المساعد
  List<DoctorClinicModel> _clinics = [];
  List<String> _scope = []; // فاضي = كل العيادات
  String? _selectedClinicId; // null = كل العيادات (جوه النطاق)
  bool _onlyToday = false;
  bool _appOnly = false;
  bool _filtersReady = false;

  String get _today => DateTime.now().toString().substring(0, 10);

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'DoctorAppointmentsScreen',
      screenClass: 'DoctorAppointmentsScreen',
    );
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)?.settings.arguments;

      if (args is Map) {
        _doctorId = args['doctorId']?.toString();
        _canManage = args['canManage'] ?? (_doctorId == null);
        _onlyToday = args['onlyToday'] == true;
        _appOnly = args['appOnly'] == true;
        final clinicId = args['clinicId']?.toString();
        if (clinicId != null && clinicId.isNotEmpty) {
          _selectedClinicId = clinicId;
        }
      } else if (args is String) {
        _doctorId = args;
        _canManage = false; // جاي String = أسيستنت
      } else {
        _doctorId = null; // الدكتور نفسه
        _canManage = true;
      }

      _loadAppointments();
      _loadClinics();
    }
  }

  void _loadAppointments() {
    final cubit = context.read<AppointmentCubit>();
    if (_doctorId != null) {
      cubit.getDoctorAppointmentsForAssistant(_doctorId!);
    } else {
      cubit.getDoctorAppointments();
    }
  }

  Future<void> _loadClinics() async {
    try {
      final ownerId = _doctorId ?? FirebaseAuth.instance.currentUser?.uid;
      if (ownerId == null) return;

      final scope = _doctorId != null ? await fetchMyClinicScope() : <String>[];
      var clinics = await fetchDoctorClinics(ownerId, onlyActive: false);
      if (scope.isNotEmpty) {
        clinics = clinics.where((c) => scope.contains(c.id)).toList();
      }
      if (!mounted) return;
      setState(() {
        _scope = scope;
        _clinics = clinics;
      });
    } catch (_) {
      // لو فشل التحميل نكمل من غير فلتر عيادات
    } finally {
      if (mounted) setState(() => _filtersReady = true);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// نطاق المساعد + العيادة المختارة من الشيبس + فلتر حجوزات اليوم/التطبيق.
  List<AppointmentModel> _visibleFrom(List<AppointmentModel> all) {
    return all.where((a) {
      if (_scope.isNotEmpty &&
          !(a.clinicId != null && _scope.contains(a.clinicId))) {
        return false;
      }
      if (_selectedClinicId != null && a.clinicId != _selectedClinicId) {
        return false;
      }
      if (_onlyToday && a.date != _today) {
        return false;
      }
      if (_appOnly &&
          (a.patientId.trim().startsWith('walk-in') ||
              a.time.trim() == 'حجز يدوي')) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final deepBlue = Color.lerp(AppColors.blueColor, Colors.black, 0.24)!;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        backgroundColor: AppColors.blueColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.blueColor, deepBlue],
            ),
          ),
        ),
        title: Text(
          _onlyToday
              ? (isAr ? "جدول اليوم" : "Today's Schedule")
              : (isAr ? "المواعيد" : "Appointments"),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
          ),
          isScrollable: true,
          tabs: const [
            Tab(text: "الكل"),
            Tab(text: "انتظار"),
            Tab(text: "مؤكد"),
            Tab(text: "مكتمل"),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_clinics.length > 1) _buildClinicChips(),
          if (_onlyToday || _appOnly) _buildActiveFilterBanner(),
          Expanded(
            child: BlocBuilder<AppointmentCubit, AppointmentState>(
              builder: (context, state) {
                if (!_filtersReady) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is AppointmentLoading) {
                  if (_lastAppointments.isNotEmpty) {
                    return _buildTabBarView(_lastAppointments);
                  }
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is AppointmentSuccess) {
                  _lastAppointments = state.appointments;
                  return _buildTabBarView(state.appointments);
                }
                return _emptyState();
              },
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────────── Clinic chips ─────────────────────────
  Widget _buildClinicChips() {
    Widget chip(String label, String? id) {
      final selected = _selectedClinicId == id;
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: GestureDetector(
          onTap: () => setState(() => _selectedClinicId = id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? AppColors.blueColor : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? AppColors.blueColor : const Color(0xFFE2E8F0),
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: AppColors.blueColor.withValues(alpha: 0.22),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : [],
            ),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : const Color(0xFF475569),
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 50,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          chip('كل العيادات', null),
          for (final c in _clinics) chip(c.name, c.id),
        ],
      ),
    );
  }

  Widget _buildActiveFilterBanner() {
    final label = _onlyToday && _appOnly
        ? 'حجوزات اليوم من التطبيق فقط'
        : (_onlyToday ? 'حجوزات اليوم فقط' : 'حجوزات التطبيق فقط');
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.blueColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.blueColor.withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.filter_alt_outlined, size: 18, color: AppColors.blueColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: AppColors.blueColor,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            onPressed: () => setState(() {
              _onlyToday = false;
              _appOnly = false;
            }),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'عرض الكل',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(
                color: Color(0xFFE2E8F0),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.event_busy_rounded,
                size: 38,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              "لا يوجد مواعيد",
              style: TextStyle(
                color: Color(0xFF0F172A),
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              "ستظهر المواعيد هنا فور حجز المرضى",
              style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBarView(List<AppointmentModel> all) {
    final appointments = _visibleFrom(all);
    return TabBarView(
      controller: _tabController,
      children: [
        _buildList(appointments),
        _buildList(appointments.where((a) => a.status == 'pending').toList()),
        _buildList(appointments.where((a) => a.status == 'confirmed').toList()),
        _buildList(appointments.where((a) => a.status == 'completed').toList()),
      ],
    );
  }

  Widget _buildList(List<AppointmentModel> appointments) {
    if (appointments.isEmpty) return _emptyState();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: appointments.length,
      itemBuilder: (context, index) {
        final apt = appointments[index];
        final card = _buildAppointmentCard(apt);

        return Dismissible(
          key: Key(apt.id),
          // المساعد من غير صلاحية إدارة مينفعش يحذف (الـ rules هترفض)
          direction:
          _canManage ? DismissDirection.endToStart : DismissDirection.none,
          background: Container(
            alignment: AlignmentDirectional.centerEnd,
            padding: const EdgeInsetsDirectional.only(end: 20),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
                color: Colors.red, borderRadius: BorderRadius.circular(20)),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.delete, color: Colors.white),
                Text("حذف",
                    style: TextStyle(color: Colors.white, fontSize: 11)),
              ],
            ),
          ),
          confirmDismiss: (_) async {
            bool confirm = false;
            await showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text("حذف الموعد"),
                content: const Text("هل تريد حذف هذا الموعد نهائياً؟"),
                actions: [
                  TextButton(
                      onPressed: () {
                        confirm = false;
                        Navigator.pop(ctx);
                      },
                      child: const Text("إلغاء")),
                  ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red),
                      onPressed: () {
                        confirm = true;
                        Navigator.pop(ctx);
                      },
                      child: const Text("حذف",
                          style: TextStyle(color: Colors.white))),
                ],
              ),
            );
            return confirm;
          },
          onDismissed: (_) {
            context.read<AppointmentCubit>().deleteAppointment(apt.id);
          },
          child: card,
        );
      },
    );
  }

  // ───────────────────────── Card ─────────────────────────
  Widget _pill(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppointmentCard(AppointmentModel apt) {
    final clinicName = (apt.clinicName ?? '').trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: apt.statusColor.withValues(alpha: 0.25)),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.grey.shade200,
                backgroundImage: apt.patientPhotoUrl != null
                    ? NetworkImage(apt.patientPhotoUrl!)
                    : null,
                child: apt.patientPhotoUrl == null
                    ? const Icon(Icons.person, color: Colors.grey, size: 24)
                    : null,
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
                          fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    if (apt.patientPhone.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.phone_outlined,
                              size: 13, color: AppColors.blueColor),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              apt.patientPhone,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.blueColor,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: apt.statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  apt.statusAr,
                  style: TextStyle(
                    color: apt.statusColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _pill(Icons.calendar_today_outlined, formatDateAr(apt.date),
                  Colors.grey.shade700),
              _pill(Icons.access_time, formatTimeAr(apt.time),
                  Colors.grey.shade700),
              if (clinicName.isNotEmpty)
                _pill(Icons.local_hospital_outlined, clinicName,
                    AppColors.blueColor),
            ],
          ),

          if (apt.notes?.isNotEmpty == true) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.notes, size: 15, color: Colors.grey),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(apt.notes ?? '',
                        style: const TextStyle(
                            color: Colors.grey, fontSize: 12.5)),
                  ),
                ],
              ),
            ),
          ],

          // ملخص قبل الكشف
          if (apt.preExamSummary != null) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: () {
                PreExamSummaryCard.showSummaryDialog(
                  context,
                  summary: apt.preExamSummary!,
                  patientName: apt.patientName,
                );
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.blueColor.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.assignment_outlined,
                        color: AppColors.blueColor, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "ملخص قبل الكشف: ${apt.preExamSummary!.symptoms.join(', ')} (${apt.preExamSummary!.severity})",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.blueColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios,
                        color: AppColors.blueColor, size: 14),
                  ],
                ),
              ),
            ),
          ],

          if (apt.status == 'pending' && _canManage) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.greenColor,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => context
                        .read<AppointmentCubit>()
                        .confirmAppointment(apt.id),
                    child: const Text("تأكيد ✅",
                        style: TextStyle(color: Colors.white)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => context
                        .read<AppointmentCubit>()
                        .cancelAppointment(apt.id),
                    child: const Text("إلغاء ❌",
                        style: TextStyle(color: Colors.red)),
                  ),
                ),
              ],
            ),
          ],

          if ((apt.status == 'confirmed' ||
              apt.status == 'in_consultation' ||
              apt.status == 'waiting' ||
              apt.status == 'in_queue') &&
              _canManage) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.blueColor,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => context
                        .read<AppointmentCubit>()
                        .completeAppointment(apt.id),
                    child: const Text("إنهاء 🏁",
                        style: TextStyle(color: Colors.white)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => context
                        .read<AppointmentCubit>()
                        .cancelAppointment(apt.id),
                    child: const Text("إلغاء ❌",
                        style: TextStyle(color: Colors.red)),
                  ),
                ),
                // الروشتة الإلكترونية: للمرضى المسجلين على التطبيق فقط (مش walk-in)
                if (_doctorId == null &&
                    apt.patientId.isNotEmpty &&
                    !apt.patientId.startsWith('walk-in') &&
                    apt.patientId.length >= 20) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: AppColors.greenColor),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.pushNamed(
                          context,
                          WritePrescriptionScreen.route,
                          arguments: {
                            'patientId': apt.patientId,
                            'patientName': apt.patientName,
                          },
                        );
                      },
                      icon: Icon(Icons.edit_note,
                          color: AppColors.greenColor, size: 18),
                      label: Text("روشتة",
                          style: TextStyle(color: AppColors.greenColor)),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}