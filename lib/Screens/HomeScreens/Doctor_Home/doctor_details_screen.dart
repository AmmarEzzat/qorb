// lib/Screens/doctors/doctor_details_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/book_appointment_screen.dart';
import 'package:shafy/Screens/clinics/clinic_picker.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/clinics/model/doctor_clinic_model.dart';
import 'package:shafy/features/organization/model/organization_model.dart';
import 'package:shafy/features/rating/rating_cupit.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/appoinment_format.dart';
import 'package:shafy/widget/rating_widget.dart';
import 'package:shafy/widget/review_widget.dart';

class DoctorDetailsScreen extends StatefulWidget {
  static const String route = "DoctorDetailsScreen";
  const DoctorDetailsScreen({super.key});

  @override
  State<DoctorDetailsScreen> createState() => _DoctorDetailsScreenState();
}

class _DoctorDetailsScreenState extends State<DoctorDetailsScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'DoctorDetailsScreen',
      screenClass: 'DoctorDetailsScreen',
    );
  }

  late UserModel doctor;
  DateTime selectedDate = DateTime.now();
  bool _initialized = false;

  // دكتور مؤسسي: كل عيادة شغال فيها = Assignment. فاضية = دكتور مستقل.
  List<DoctorClinicAssignmentModel> _assignments = [];
  DoctorClinicAssignmentModel? _selectedAssignment;
  bool _loadingAssignments = true;
  String? _preferredAssignmentId;

  // عيادات الدكتور المستقل (doctorClinics). فاضية = السلوك القديم (جدول الدكتور).
  List<DoctorClinicModel> _clinics = [];
  DoctorClinicModel? _selectedClinic;

  final List<DateTime> nextDays =
  List.generate(7, (i) => DateTime.now().add(Duration(days: i)));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_initialized) {
      _initialized = true;

      final args = ModalRoute.of(context)!.settings.arguments;
      if (args is UserModel) {
        doctor = args;
      } else if (args is Map) {
        doctor = args['doctor'] as UserModel;
        _preferredAssignmentId = args['assignmentId'] as String?;
      } else {
        throw ArgumentError('DoctorDetailsScreen expects UserModel or Map');
      }

      context.read<RatingCubit>().getDoctorRating(doctor.uid);

      _loadAssignmentsThenSlots();
    }
  }

  bool _hasTerms(DoctorClinicAssignmentModel a) =>
      a.consultationFee > 0 &&
      a.workingDays.isNotEmpty &&
      a.startTime.isNotEmpty &&
      a.endTime.isNotEmpty;

  Future<void> _loadAssignmentsThenSlots() async {
    // المؤسسات متقفلة مؤقتاً (الكود القديم محفوظ في branch feature/organizations)
    // try {
    //   final result = await FirebaseFirestore.instance
    //       .collection('doctorClinicAssignments')
    //       .where('doctorId', isEqualTo: doctor.uid)
    //       .where('status', isEqualTo: 'accepted')
    //       .get();
    //
    //   final assignments = result.docs
    //       .map((d) => DoctorClinicAssignmentModel.fromJson(d.data(), d.id))
    //       .where(_hasTerms)
    //       .toList();
    //
    //   DoctorClinicAssignmentModel? selected;
    //   if (_preferredAssignmentId != null) {
    //     for (final a in assignments) {
    //       if (a.id == _preferredAssignmentId) {
    //         selected = a;
    //         break;
    //       }
    //     }
    //   }
    //   selected ??= assignments.isNotEmpty ? assignments.first : null;
    //
    //   if (!mounted) return;
    //   setState(() {
    //     _assignments = assignments;
    //     _selectedAssignment = selected;
    //     _loadingAssignments = false;
    //   });
    // } catch (e) {
    //   debugPrint('ASSIGNMENTS LOAD ERROR: $e');
    //   if (!mounted) return;
    //   setState(() => _loadingAssignments = false);
    // }

    // ضروري: من غيره شاشة المواعيد تفضل تلف (بتستنى _loadingAssignments)
    if (mounted) setState(() => _loadingAssignments = false);

    // عيادات الدكتور المستقل
    if ((doctor.organizationId ?? '').isEmpty) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('doctorClinics')
            .where('doctorId', isEqualTo: doctor.uid)
            .get();
        final clinics = snap.docs
            .map((d) => DoctorClinicModel.fromJson(d.data(), d.id))
            .where((c) => c.isActive)
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));
        if (mounted && clinics.isNotEmpty) {
          setState(() {
            _clinics = clinics;
            _selectedClinic = clinics.first;
          });
        }
      } catch (e) {
        debugPrint('CLINICS LOAD ERROR: $e');
      }
    }

    if (!mounted) return;
    _loadSlots(_bestDate());
  }

  void _loadSlots(DateTime date) {
    final dateStr = _formatDate(date);

    if (_selectedClinic != null) {
      // دكتور مستقل عنده عيادات: الجدول من العيادة المختارة
      context.read<AppointmentCubit>().getAvailableSlotsForClinic(
        doctorId: doctor.uid,
        date: dateStr,
        clinic: _selectedClinic!,
      );
    } else if (_selectedAssignment != null) {
      // دكتور مؤسسي
      context.read<AppointmentCubit>().getAvailableSlotsFromAssignment(
        doctorId: doctor.uid,
        date: dateStr,
        workingDays: _selectedAssignment!.workingDays,
        startTime: _selectedAssignment!.startTime,
        endTime: _selectedAssignment!.endTime,
        appointmentDuration: _selectedAssignment!.appointmentDuration,
      );
    } else {
      // دكتور مستقل من غير عيادات: السلوك القديم
      context.read<AppointmentCubit>().getAvailableSlots(
        doctorId: doctor.uid,
        date: dateStr,
      );
    }
    setState(() => selectedDate = date);
  }

  void _selectAssignment(DoctorClinicAssignmentModel a) {
    setState(() => _selectedAssignment = a);
    _loadSlots(_bestDate());
  }

  void _selectClinic(DoctorClinicModel c) {
    setState(() => _selectedClinic = c);
    _loadSlots(_bestDate());
  }

  static const _dayKeys = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday',
    'Friday', 'Saturday', 'Sunday',
  ];

  static const _dayCodes = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
  String _code(String s) =>
      s.length >= 3 ? s.toLowerCase().substring(0, 3) : s.toLowerCase();

  /// العيادة المختارة مش شغالة اليوم ده؟
  bool _isClosedOn(DateTime d) {
    final c = _selectedClinic;
    if (c != null) return !c.dayOf(_dayKeys[d.weekday - 1]).isWorking;
    final a = _selectedAssignment;
    if (a != null) {
      return !a.workingDays.map(_code).contains(_dayCodes[d.weekday - 1]);
    }
    return false;
  }

  /// اليوم الحالي لو العيادة شغالة فيه، وإلا أول يوم شغال في الأسبوع.
  DateTime _bestDate() {
    if (!_isClosedOn(selectedDate)) return selectedDate;
    for (final d in nextDays) {
      if (!_isClosedOn(d)) return d;
    }
    return selectedDate;
  }

  String _formatDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String _getDayName(DateTime date) {
    const days = [
      'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد',
    ];
    return days[date.weekday - 1];
  }

  String _getMonthName(int month) {
    const months = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
    ];
    return months[month - 1];
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  // ───────────────────────── UI helpers ─────────────────────────
  Widget _surface({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(15),
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE8EEF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.045),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _sectionTitle(IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 19, color: AppColors.blueColor),
          const SizedBox(width: 8),
          Text(title,
              style:
              const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
        ],
      ),
    );
  }

  Widget _headerCard(double? price) {
    final photo = doctor.photoUrl;
    return _surface(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              color: AppColors.blueColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: AppColors.blueColor.withValues(alpha: 0.16),
                width: 1.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20.5),
              child: photo != null && photo.isNotEmpty
                  ? Image.network(
                      photo,
                      fit: BoxFit.cover,
                      loadingBuilder: (_, child, progress) {
                        if (progress == null) return child;
                        return const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        );
                      },
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.medical_services_outlined,
                        color: AppColors.blueColor,
                        size: 40,
                      ),
                    )
                  : const Icon(
                      Icons.medical_services_outlined,
                      color: AppColors.blueColor,
                      size: 40,
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'د. ${doctor.name ?? ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 19,
                            height: 1.25),
                      ),
                    ),
                    if (doctor.isVerified == true) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.verified,
                          color: Color(0xFF1E9E5A), size: 19),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.blueColor.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    doctor.specialization ?? '',
                    style: TextStyle(
                      color: AppColors.blueColor,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                RatingWidget(doctorId: doctor.uid, interactive: true),
                if (price != null && price > 0) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppColors.greenColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.payments_outlined,
                            size: 16, color: AppColors.greenColor),
                        const SizedBox(width: 6),
                        Text(
                          'سعر الكشف ${price.toStringAsFixed(0)} جنيه',
                          style: TextStyle(
                            color: AppColors.greenColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _assignmentChips() {
    return _surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(Icons.local_hospital_outlined, 'اختار الفرع'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _assignments.map((a) {
              final selected = _selectedAssignment?.id == a.id;
              return ChoiceChip(
                label: Text('${a.branchName} — ${a.clinicName}'),
                selected: selected,
                selectedColor: AppColors.blueColor,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : Colors.grey.shade700,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => _selectAssignment(a),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 10),
        Text(label,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
        const Spacer(),
        Flexible(
          child: Text(value,
              textAlign: TextAlign.end,
              style:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        ),
      ],
    );
  }

  Widget _daysSelector() {
    return SizedBox(
      height: 86,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: nextDays.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final day = nextDays[index];
          final isSelected = _formatDate(day) == _formatDate(selectedDate);
          final closed = _isClosedOn(day);

          return GestureDetector(
            onTap: () => _loadSlots(day),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 72,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.blueColor
                    : (closed ? const Color(0xFFF1F5F9) : Colors.white),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? AppColors.blueColor
                      : const Color(0xFFE2E8F0),
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.blueColor.withValues(alpha: 0.28),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : [],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _isToday(day) ? 'اليوم' : _getDayName(day),
                    style: TextStyle(
                      color: isSelected ? Colors.white70 : Colors.grey,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${day.day}',
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : (closed ? Colors.grey : Colors.black87),
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    closed ? 'مغلق' : _getMonthName(day.month),
                    style: TextStyle(
                      color: isSelected ? Colors.white70 : Colors.grey,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _workingHoursSummary() {
    return BlocBuilder<AppointmentCubit, AppointmentState>(
      builder: (context, state) {
        if (state is ScheduleLoaded && state.schedule.isNotEmpty) {
          final start = (state.schedule['startTime'] ?? '').toString();
          final end = (state.schedule['endTime'] ?? '').toString();
          if (start.isNotEmpty && end.isNotEmpty) {
            return Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.blueColor.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.access_time,
                        size: 16, color: AppColors.blueColor),
                    const SizedBox(width: 6),
                    Text(
                      'مواعيد العمل: من ${formatTimeAr(start)} إلى ${formatTimeAr(end)}',
                      style: TextStyle(
                        color: AppColors.blueColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
        }
        return const SizedBox();
      },
    );
  }

  Widget _slotsArea() {
    return BlocBuilder<AppointmentCubit, AppointmentState>(
      builder: (context, state) {
        if (state is AppointmentLoading || _loadingAssignments) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (state is ScheduleLoaded) {
          if (state.availableSlots.isEmpty) {
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 14),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Icon(Icons.event_busy_outlined,
                      color: Colors.grey.shade400, size: 30),
                  const SizedBox(height: 8),
                  Text(
                    _isClosedOn(selectedDate)
                        ? 'العيادة مش شغالة اليوم ده'
                        : 'لا توجد مواعيد متاحة اليوم',
                    style: const TextStyle(
                        color: Colors.grey, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text('جرب يوماً آخر',
                      style: TextStyle(
                          color: Colors.grey.shade500, fontSize: 12.5)),
                ],
              ),
            );
          }

          return Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: state.availableSlots.map((slot) {
                return Material(
                  color: AppColors.blueColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: () => _onSlotTap(slot),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.blueColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        formatTimeAr(slot),
                        style: const TextStyle(
                          color: AppColors.blueColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          );
        }
        return const SizedBox();
      },
    );
  }

  void _onSlotTap(String slot) {
    final fee = _selectedClinic?.consultationFee ??
        _selectedAssignment?.consultationFee ??
        doctor.consultationPrice;
    if (fee == null || fee <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('سعر الكشف غير محدد لهذا الدكتور، تعذر الحجز')));
      return;
    }

    Navigator.pushNamed(
      context,
      BookAppointmentScreen.route,
      arguments: {
        'doctor': doctor,
        'date': _formatDate(selectedDate),
        'time': slot, // بنبعت القيمة الخام HH:mm
        'consultationFee': fee,
        if (_selectedClinic != null) ...{
          'clinicId': _selectedClinic!.id,
          'clinicName': _selectedClinic!.name,
        },
        if (_selectedAssignment != null) ...{
          'organizationId': _selectedAssignment!.organizationId,
          'branchId': _selectedAssignment!.branchId,
          'branchName': _selectedAssignment!.branchName,
          'clinicId': _selectedAssignment!.clinicId,
          'clinicName': _selectedAssignment!.clinicName,
          'assignmentId': _selectedAssignment!.id,
        },
      },
    );
  }

  // ───────────────────────── Build ─────────────────────────
  @override
  Widget build(BuildContext context) {
    // السعر: لو فيه عيادة مختارة سعرها هو الأساس.
    final displayPrice = _selectedClinic?.consultationFee ??
        _selectedAssignment?.consultationFee ??
        doctor.consultationPrice;

    // لما فيه عيادات، الـ ClinicPicker هو اللي بيعرض العنوان
    final String? displayLocation = _selectedClinic != null
        ? null
        : (_selectedAssignment != null
        ? '${_selectedAssignment!.branchName} — ${_selectedAssignment!.clinicName}'
        : doctor.clinicAddress);

    return SafeArea(
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6F8),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.black),
          title: const Text(
            'بيانات الطبيب',
            style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w800,
                fontSize: 17),
          ),
          centerTitle: false,
          // actions: [
          //   IconButton(
          //     icon: const Icon(Icons.share_outlined, color: Colors.grey),
          //     onPressed: () {},
          //   ),
          // ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            _headerCard(displayPrice),

            // عيادات الدكتور المستقل
            if (_clinics.isNotEmpty)
              _surface(
                child: ClinicPicker(
                  clinics: _clinics,
                  selectedId: _selectedClinic?.id,
                  onSelect: _selectClinic,
                ),
              ),

            // فروع دكتور المؤسسة
            if (_assignments.length > 1) _assignmentChips(),

            // عنوان قديم / فرع مؤسسة (لما مفيش ClinicPicker)
            if (displayLocation?.isNotEmpty == true)
              _surface(
                child: Row(
                  children: [
                    Icon(
                      _selectedAssignment != null
                          ? Icons.local_hospital_outlined
                          : Icons.location_on,
                      color: _selectedAssignment != null
                          ? Colors.indigo
                          : Colors.red,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        displayLocation!,
                        style: TextStyle(
                            color: Colors.grey.shade800, fontSize: 13.5),
                      ),
                    ),
                  ],
                ),
              ),

            // نبذة
            _surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle(Icons.info_outline, 'معلومات عن الدكتور'),
                  Text(
                    doctor.summary?.isNotEmpty == true
                        ? doctor.summary!
                        : 'لم يضف الدكتور نبذة بعد',
                    style: TextStyle(
                      color: doctor.summary?.isNotEmpty == true
                          ? Colors.grey.shade800
                          : Colors.grey,
                      fontSize: 13.5,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Divider(height: 1, color: Colors.grey.shade200),
                  // const SizedBox(height: 14),
                  // _infoRow(Icons.badge_outlined, 'رقم النقابة',
                  //     doctor.licenseNumber ?? '-', AppColors.blueColor),
                  const SizedBox(height: 12),
                  _infoRow(Icons.medical_services_outlined, 'التخصص',
                      doctor.specialization ?? '-', Colors.orange),
                ],
              ),
            ),

            // الحجز
            _surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle(Icons.event_available_outlined,
                      'اختر ميعاد حجزك'),
                  _daysSelector(),
                  _workingHoursSummary(),
                  _slotsArea(),
                ],
              ),
            ),

            // التقييمات
            ReviewWidget(
              doctorId: doctor.uid,
              canReview: true,
            ),
          ],
        ),
      ),
    );
  }
}