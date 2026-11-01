// lib/Screens/doctors/doctor_details_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/book_appointment_screen.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/organization/model/organization_model.dart';
import 'package:shafy/features/rating/rating_cupit.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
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

  // ← جديد: لو الدكتور ده مؤسسي، هنا هتتخزن كل الـ Assignments بتاعته
  // (كل عيادة شغال فيها = عنصر منفصل). لو القايمة فاضية، يبقى دكتور
  // مستقل والسلوك القديم كله بيفضل شغال زي ما هو بالظبط.
  List<DoctorClinicAssignmentModel> _assignments = [];
  DoctorClinicAssignmentModel? _selectedAssignment;
  bool _loadingAssignments = true;
  String? _preferredAssignmentId;

  final List<DateTime> nextDays = List.generate(7,
          (i) => DateTime.now().add(Duration(days: i)));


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

  // ← جديد: أول حاجة نتأكد هل الدكتور ده عنده عيادات مؤسسية ولا لأ،
  // وبعدين على أساسها نقرر نجيب المواعيد منين.
  Future<void> _loadAssignmentsThenSlots() async {
    try {
      final result = await FirebaseFirestore.instance
          .collection('doctorClinicAssignments')
          .where('doctorId', isEqualTo: doctor.uid)
          .where('status', isEqualTo: 'accepted')
          .get();

      final assignments = result.docs
          .map((d) => DoctorClinicAssignmentModel.fromJson(d.data(), d.id))
          .toList();

      DoctorClinicAssignmentModel? selected;
      if (_preferredAssignmentId != null) {
        for (final a in assignments) {
          if (a.id == _preferredAssignmentId) {
            selected = a;
            break;
          }
        }
      }
      selected ??= assignments.isNotEmpty ? assignments.first : null;

      if (!mounted) return;
      setState(() {
        _assignments = assignments;
        _selectedAssignment = selected;
        _loadingAssignments = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingAssignments = false);
    }

    _loadSlots(selectedDate);
  }

  void _loadSlots(DateTime date) {
    final dateStr = _formatDate(date);

    if (_selectedAssignment != null) {
      // ← دكتور مؤسسي: المواعيد من جدول العيادة المختارة
      context.read<AppointmentCubit>().getAvailableSlotsFromAssignment(
        doctorId: doctor.uid,
        date: dateStr,
        workingDays: _selectedAssignment!.workingDays,
        startTime: _selectedAssignment!.startTime,
        endTime: _selectedAssignment!.endTime,
        appointmentDuration: _selectedAssignment!.appointmentDuration,
      );
    } else {
      // ← دكتور مستقل: نفس السلوك القديم تمامًا، من غير أي تغيير
      context.read<AppointmentCubit>().getAvailableSlots(
        doctorId: doctor.uid,
        date: dateStr,
      );
    }
    setState(() => selectedDate = date);
  }

  void _selectAssignment(DoctorClinicAssignmentModel a) {
    setState(() => _selectedAssignment = a);
    _loadSlots(selectedDate);
  }

  String _formatDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String _getDayName(DateTime date) {
    const days = ['الاثنين', 'الثلاثاء', 'الأربعاء',
      'الخميس', 'الجمعة', 'السبت', 'الأحد'];
    return days[date.weekday - 1];
  }

  String _getMonthName(int month) {
    const months = ['يناير', 'فبراير', 'مارس', 'أبريل',
      'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر',
      'أكتوبر', 'نوفمبر', 'ديسمبر'];
    return months[month - 1];
  }

  String _formatTimeDisplay(String time24) {
    if (time24.isEmpty) return '';
    try {
      final parts = time24.split(':');
      var hour = int.parse(parts[0]);
      final minute = parts[1];
      final period = hour >= 12 ? 'م' : 'ص';
      if (hour > 12) hour -= 12;
      if (hour == 0) hour = 12;
      return "${hour.toString().padLeft(2, '0')}:$minute $period";
    } catch (_) {
      return time24;
    }
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    // ← السعر المعروض: لو فيه عيادة مختارة، سعرها هو الأساس (مش سعر
    // البروفايل العام)، لأن السعر ممكن يختلف من عيادة لعيادة.
    final displayPrice = _selectedAssignment?.consultationFee ?? doctor.consultationPrice;
    final displayLocation = _selectedAssignment != null
        ? "${_selectedAssignment!.branchName} — ${_selectedAssignment!.clinicName}"
        : doctor.clinicAddress;

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: IconThemeData(color: Colors.black),
          title: Text("بيانات الطبيب",
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: AppSizes.lg,
              )),
          centerTitle: false,
          actions: [
            IconButton(
              icon: Icon(Icons.share_outlined, color: Colors.grey),
              onPressed: () {},
            ),
          ],
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              // Doctor Header Card
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text("دكتور ${doctor.name ?? ''}",

                            style: TextStyle(
                                fontSize: AppSizes.xl2, fontWeight: FontWeight.bold)),
                        AppSpacing.hXL,
                        Text(doctor.specialization ?? '',
                            style: TextStyle(
                                color: AppColors.blueColor, fontSize: AppSizes.md)),
                        AppSpacing.hMD,

                        Padding(
                          padding: AppSpacing.screenPadding,

                          child: RatingWidget(

                            doctorId: doctor.uid,
                            interactive: true,
                          ),
                        ),

                        AppSpacing.hMD,

                        // ← السعر (بيتحدث حسب العيادة المختارة لو مؤسسي)
                        if (displayPrice != null && displayPrice > 0)
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceXS),
                            decoration: BoxDecoration(
                              color: AppColors.greenColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                            ),
                            child: Text(
                                "سعر الكشف: "
                                    "${displayPrice.toStringAsFixed(0)} جنيه",
                                style: TextStyle(
                                  color: AppColors.greenColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: AppSizes.md,
                                )),
                          ),
                      ],
                    ),
                  ),

                  AppSpacing.wLG,

                  // ← الصورة
                  Container(
                    width: AppSizes.w(40), height: AppSizes.h(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                      color: AppColors.blueColor.withValues(alpha: 0.1),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                      child: doctor.photoUrl != null
                          ? Image.network(

                        doctor.photoUrl!,

                        fit: BoxFit.cover,
                        loadingBuilder: (_, child, progress) {
                          if (progress == null) return child;
                          return Center(
                              child: CircularProgressIndicator(
                                  strokeWidth: 2));
                        },
                        errorBuilder: (_, __, ___) => Icon(
                            Icons.medical_services_outlined,
                            color: AppColors.blueColor, size: AppSizes.iconXL),
                      )
                          : Icon(Icons.medical_services_outlined,
                          color: AppColors.blueColor, size: AppSizes.iconXL),
                    ),
                  ),
                ],
              ),

              AppSpacing.hXX,

              // ← جديد: لو الدكتور شغال في أكتر من عيادة، اختار الفرع
              // الأول. مش ظاهر خالص لو دكتور مستقل (_assignments فاضية).
              if (_assignments.length > 1)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SizedBox(
                    height: 40,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _assignments.length,
                      itemBuilder: (context, i) {
                        final a = _assignments[i];
                        final isSelected = _selectedAssignment?.id == a.id;
                        return GestureDetector(
                          onTap: () => _selectAssignment(a),
                          child: Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.blueColor : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: isSelected ? AppColors.blueColor : Colors.grey.shade300),
                            ),
                            child: Text("${a.branchName} — ${a.clinicName}",
                                style: TextStyle(
                                    color: isSelected ? Colors.white : Colors.grey.shade700,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold)),
                          ),
                        );
                      },
                    ),
                  ),
                ),

              if (displayLocation?.isNotEmpty == true)
                Container(
                  padding: AppSpacing.cardPaddingSM,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(
                          _selectedAssignment != null
                              ? Icons.local_hospital_outlined
                              : Icons.location_on,
                          color: _selectedAssignment != null ? Colors.indigo : Colors.red,
                          size: AppSizes.iconSM),
                      AppSpacing.wXS,
                      Expanded(
                          child: Text(
                              displayLocation!,
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontSize: AppSizes.md,
                              ))),
                    ],
                  ),
                ),
              AppSpacing.hLG,

              Container(
                width: double.infinity,
                color: Colors.white,
                margin: EdgeInsets.only(top: AppSizes.spaceSM),
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text("معلومات عن الدكتور",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: AppSizes.lg,
                            )),
                        AppSpacing.wXS,
                        Icon(Icons.info_outline,
                            color: AppColors.blueColor, size: AppSizes.iconSM),
                      ],
                    ),
                    AppSpacing.hMD,

                    // ← Summary
                    if (doctor.summary?.isNotEmpty == true)
                      Text(
                        doctor.summary!,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: AppSizes.md,
                          height: 1.6,
                        ),
                        textAlign: TextAlign.right,
                      )
                    else
                      Text(
                        "لم يضف الدكتور نبذة بعد",
                        style: TextStyle(color: Colors.grey, fontSize: AppSizes.md),
                      ),


                    Divider(),
                    AppSpacing.hMD,

                    // Verified
                    if (doctor.isVerified == true) ...[

                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text("طبيب موثق",
                              style: TextStyle(
                                  color: Colors.green, fontSize: AppSizes.md)),
                          AppSpacing.wXS,
                          Icon(Icons.verified,
                              color: Colors.green, size: AppSizes.iconSM),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              AppSpacing.hSM,


              Container(
                width: double.infinity,
                color: Colors.white,
                padding: AppSpacing.cardPadding,
                child: Column(
                  children: [
                    _infoRow(Icons.badge_outlined,
                        "رقم النقابة", doctor.licenseNumber ?? '-',
                        AppColors.blueColor),
                    Divider(height: AppSizes.spaceLG),
                    _infoRow(Icons.medical_services_outlined,
                        "التخصص", doctor.specialization ?? '-',
                        Colors.orange),
                  ],
                ),
              ),

              AppSpacing.hSM,

              // Appointment Slots
              Container(
                width: double.infinity,
                color: Colors.white,
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text("اختر ميعاد حجزك",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: AppSizes.lg,
                        )),
                    AppSpacing.hMD,

                    // Days Selector
                    SizedBox(
                      height: AppSizes.h(9),
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        reverse: true,
                        itemCount: nextDays.length,
                        itemBuilder: (context, index) {
                          final day = nextDays[index];
                          final isSelected = _formatDate(day) ==
                              _formatDate(selectedDate);
                          return GestureDetector(
                            onTap: () => _loadSlots(day),
                            child: Container(
                              width: 70,
                              margin: EdgeInsets.only(left: AppSizes.spaceSM),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.blueColor
                                    : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                                border: Border.all(
                                    color: isSelected
                                        ? AppColors.blueColor
                                        : Colors.grey.shade300),
                              ),
                              child: Column(
                                mainAxisAlignment:
                                MainAxisAlignment.center,
                                children: [
                                  Text(
                                      _isToday(day) ? "اليوم"
                                          : _getDayName(day),
                                      style: TextStyle(
                                        color: isSelected
                                            ? Colors.white : Colors.grey,
                                        fontSize: AppSizes.sm,
                                        fontWeight: FontWeight.bold,
                                      )),
                                  AppSpacing.hXS,
                                  Text(
                                      "${day.day} ${_getMonthName(day.month)}",
                                      style: TextStyle(
                                        color: isSelected
                                            ? Colors.white : Colors.black,
                                        fontSize: AppSizes.sm,
                                      )),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    AppSpacing.hXL,

                    // Working Hours Summary
                    BlocBuilder<AppointmentCubit, AppointmentState>(
                      builder: (context, state) {
                        if (state is ScheduleLoaded && state.schedule.isNotEmpty) {
                          final start = state.schedule['startTime'] ?? '';
                          final end = state.schedule['endTime'] ?? '';
                          if (start.isNotEmpty && end.isNotEmpty) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    "مواعيد العمل: من ${_formatTimeDisplay(start)} إلى ${_formatTimeDisplay(end)}",
                                    style: TextStyle(
                                      color: AppColors.blueColor,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(Icons.access_time, size: 14, color: AppColors.blueColor),
                                ],
                              ),
                            );
                          }
                        }
                        return const SizedBox();
                      },
                    ),

                    // Available Slots
                    BlocBuilder<AppointmentCubit, AppointmentState>(
                      builder: (context, state) {
                        if (state is AppointmentLoading || _loadingAssignments) {
                          return Center(
                              child: Padding(
                                padding: EdgeInsets.all(AppSizes.spaceXL),
                                child: CircularProgressIndicator(),
                              ));
                        }
                        if (state is ScheduleLoaded) {
                          if (state.availableSlots.isEmpty) {
                            return Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(AppSizes.spaceLG),
                              decoration: BoxDecoration(
                                  color: Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                              child: Center(
                                child: Column(
                                  children: [
                                    Icon(Icons.event_busy_outlined,
                                        color: Colors.grey, size: AppSizes.iconLG),
                                    AppSpacing.hSM,
                                    Text(
                                        "لا توجد مواعيد متاحة اليوم",
                                        style: AppStyles.bodyMD.copyWith(
                                            color: Colors.grey)),
                                    AppSpacing.hXS,
                                    Text(
                                        "جرب يوماً آخر",
                                        style: AppStyles.bodySM),
                                  ],
                                ),
                              ),
                            );
                          }
                          return Wrap(
                            spacing: AppSizes.spaceSM,
                            runSpacing: AppSizes.spaceSM,
                            children: state.availableSlots.map((slot) =>
                                GestureDetector(
                                  onTap: () {

                                    final effectiveFee = (_selectedAssignment != null && _selectedAssignment!.consultationFee > 0)
                                        ? _selectedAssignment!.consultationFee
                                        : (doctor.consultationPrice != null && doctor.consultationPrice! > 0
                                            ? doctor.consultationPrice!
                                            : 150.0);

                                    Navigator.pushNamed(
                                      context,
                                      BookAppointmentScreen.route,
                                      arguments: {
                                        'doctor': doctor,
                                        'date': _formatDate(selectedDate),
                                        'time': slot,
                                        'consultationFee': effectiveFee,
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
                                  },
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: AppSizes.spaceLG, vertical: AppSizes.spaceMD),
                                    decoration: BoxDecoration(
                                      color: AppColors.blueColor,
                                      borderRadius:
                                      BorderRadius.circular(AppSizes.radiusMD),
                                    ),
                                    child: Text(slot,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: AppSizes.md,
                                        )),
                                  ),
                                )).toList(),

                          );

                        }
                        return SizedBox();

                      },
                    ),
                  ],

                ),

              ),
              ReviewWidget(
                doctorId: doctor.uid,
                canReview: true, // المريض يقدر يعمل review
              ),
              SizedBox(height: AppSizes.spaceXXL),
              AppSpacing.hXL,
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label,
      String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(value,
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: AppSizes.md)),
        Row(
          children: [
            Text(label,
                style: TextStyle(color: Colors.grey, fontSize: AppSizes.sm)),
            AppSpacing.wSM,
            Icon(icon, color: color, size: AppSizes.iconSM),
          ],
        ),
      ],
    );
  }
}