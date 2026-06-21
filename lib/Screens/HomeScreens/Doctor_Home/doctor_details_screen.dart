// lib/Screens/doctors/doctor_details_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/book_appointment_screen.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/rating/rating_cupit.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/widget/rating_widget.dart';

class DoctorDetailsScreen extends StatefulWidget {
  static const String route = "DoctorDetailsScreen";
  const DoctorDetailsScreen({super.key});

  @override
  State<DoctorDetailsScreen> createState() => _DoctorDetailsScreenState();
}

class _DoctorDetailsScreenState extends State<DoctorDetailsScreen> {
  late UserModel doctor;
  DateTime selectedDate = DateTime.now();
  bool _initialized = false;

  final List<DateTime> nextDays = List.generate(7,
          (i) => DateTime.now().add(Duration(days: i)));

  @override
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_initialized) {
      _initialized = true;

      doctor = ModalRoute.of(context)!.settings.arguments as UserModel;

      context.read<RatingCubit>().getDoctorRating(doctor.uid);

      _loadSlots(selectedDate);
    }
  }

  void _loadSlots(DateTime date) {
    final dateStr = _formatDate(date);
    context.read<AppointmentCubit>().getAvailableSlots(
      doctorId: doctor.uid,
      date: dateStr,
    );
    setState(() => selectedDate = date);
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

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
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
                fontSize: 16,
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
                                fontSize: 20, fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text(doctor.specialization ?? '',
                            style: TextStyle(
                                color: AppColors.blueColor, fontSize: 14)),

                        SizedBox(height: 8),

                        // ← السعر
                        if (doctor.consultationPrice != null &&
                            doctor.consultationPrice! > 0)
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.greenColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                                "سعر الكشف: "
                                    "${doctor.consultationPrice!.toStringAsFixed(0)} جنيه",
                                style: TextStyle(
                                  color: AppColors.greenColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                )),
                          ),
                      ],
                    ),
                  ),

                  SizedBox(width: 16),

                  // ← الصورة
                  Container(
                    width: 90, height: 90,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: AppColors.blueColor.withOpacity(0.1),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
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
                            color: AppColors.blueColor, size: 40),
                      )
                          : Icon(Icons.medical_services_outlined,
                          color: AppColors.blueColor, size: 40),
                    ),
                  ),
                ],
              ),

              SizedBox(height: 16),

// ← العنوان
              if (doctor.clinicAddress?.isNotEmpty == true)
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.location_on,
                          color: Colors.red, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                          child: Text(
                              doctor.clinicAddress!,
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontSize: 13,
                              ))),
                    ],
                  ),
                ),
              SizedBox(height: 8),

              Container(
                width: double.infinity,
                color: Colors.white,
                margin: EdgeInsets.only(top: 8),
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text("معلومات عن الدكتور",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            )),
                        SizedBox(width: 8),
                        Icon(Icons.info_outline,
                            color: AppColors.blueColor, size: 18),
                      ],
                    ),
                    SizedBox(height: 12),

                    // ← Summary
                    if (doctor.summary?.isNotEmpty == true)
                      Text(
                        doctor.summary!,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 13,
                          height: 1.6,
                        ),
                        textAlign: TextAlign.right,
                      )
                    else
                      Text(
                        "لم يضف الدكتور نبذة بعد",
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),

                    SizedBox(height: 12),
                    Divider(),
                    SizedBox(height: 8),
                    RatingWidget(
                      doctorId: doctor.uid,
                      interactive: true,
                    ),
                    SizedBox(height: 8),

                    // License
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text("رقم النقابة",
                                style: TextStyle(
                                    color: Colors.grey, fontSize: 11)),
                            Text(
                                doctor.licenseNumber?.isNotEmpty == true
                                    ? doctor.licenseNumber!
                                    : "غير محدد",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                )),
                          ],
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.badge_outlined,
                            color: AppColors.blueColor, size: 20),
                      ],
                    ),

                    // Verified
                    if (doctor.isVerified == true) ...[
                      SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text("طبيب موثق",
                              style: TextStyle(
                                  color: Colors.green, fontSize: 13)),
                          SizedBox(width: 6),
                          Icon(Icons.verified,
                              color: Colors.green, size: 18),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: 8),

              // Summary
              if (doctor.summary?.isNotEmpty == true)
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text("معلومات عن الدكتور",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              )),
                          SizedBox(width: 8),
                          Icon(Icons.info_outline,
                              color: AppColors.blueColor),
                        ],
                      ),
                      SizedBox(height: 12),
                      Text(
                        doctor.summary!,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 13,
                          height: 1.6,
                        ),
                        textAlign: TextAlign.right,
                      ),
                    ],
                  ),
                ),

              SizedBox(height: 8),

              // License Info
              Container(
                width: double.infinity,
                color: Colors.white,
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    _infoRow(Icons.badge_outlined,
                        "رقم النقابة", doctor.licenseNumber ?? '-',
                        AppColors.blueColor),
                    Divider(height: 16),
                    _infoRow(Icons.medical_services_outlined,
                        "التخصص", doctor.specialization ?? '-',
                        Colors.orange),
                  ],
                ),
              ),

              SizedBox(height: 8),

              // Appointment Slots
              Container(
                width: double.infinity,
                color: Colors.white,
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text("اختر ميعاد حجزك",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        )),
                    SizedBox(height: 16),

                    // Days Selector
                    SizedBox(
                      height: 80,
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
                              margin: EdgeInsets.only(left: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.blueColor
                                    : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(12),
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
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      )),
                                  SizedBox(height: 4),
                                  Text(
                                      "${day.day} ${_getMonthName(day.month)}",
                                      style: TextStyle(
                                        color: isSelected
                                            ? Colors.white : Colors.black,
                                        fontSize: 11,
                                      )),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    SizedBox(height: 16),

                    // Available Slots
                    BlocBuilder<AppointmentCubit, AppointmentState>(
                      builder: (context, state) {
                        if (state is AppointmentLoading) {
                          return Center(
                              child: Padding(
                                padding: EdgeInsets.all(20),
                                child: CircularProgressIndicator(),
                              ));
                        }
                        if (state is ScheduleLoaded) {
                          if (state.availableSlots.isEmpty) {
                            return Center(
                                child: Padding(
                                  padding: EdgeInsets.all(20),
                                  child: Column(
                                    children: [
                                      Icon(Icons.event_busy,
                                          size: 40,
                                          color: Colors.grey.shade300),
                                      SizedBox(height: 8),
                                      Text("لا توجد مواعيد متاحة",
                                          style: TextStyle(
                                              color: Colors.grey)),
                                    ],
                                  ),
                                ));
                          }
                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: state.availableSlots.map((slot) =>
                                GestureDetector(
                                  onTap: () {

                                    Navigator.pushNamed(
                                      context,
                                      BookAppointmentScreen.route,
                                      arguments: {
                                        'doctor': doctor,
                                        'date': _formatDate(selectedDate),
                                        'time': slot,
                                      },
                                    );
                                  },
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: AppColors.blueColor,
                                      borderRadius:
                                      BorderRadius.circular(10),
                                    ),
                                    child: Text(slot,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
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

              SizedBox(height: 20),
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
                fontWeight: FontWeight.bold, fontSize: 13)),
        Row(
          children: [
            Text(label,
                style: TextStyle(color: Colors.grey, fontSize: 12)),
            SizedBox(width: 8),
            Icon(icon, color: color, size: 18),
          ],
        ),
      ],
    );
  }
}