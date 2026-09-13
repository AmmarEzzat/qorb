// lib/Screens/appointments/book_appointment_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_home_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_profile/patient_appointment_screen.dart';

import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import '../utils/Colors.dart';
import '../utils/app_Styles.dart';
import '../utils/dialog_utils.dart';


class BookAppointmentScreen extends StatefulWidget {
  static const String route = "BookAppointmentScreen";
  const BookAppointmentScreen({super.key});

  @override
  State<BookAppointmentScreen> createState() =>
      _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  final phoneController = TextEditingController();
  final notesController = TextEditingController();
  bool _initialized = false;
  bool _bookingDone = false;
  late UserModel doctor;
  late String date;
  late String time;
  String? organizationId;
  String? branchId;
  String? branchName;
  String? clinicId;
  String? clinicName;
  String? assignmentId;
  double? consultationFee;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)!.settings.arguments
      as Map<String, dynamic>;
      doctor = args['doctor'] as UserModel;
      date = (args['date'] as String?) ?? '';
      time = (args['time'] as String?) ?? '';
      organizationId = args['organizationId'] as String?;
      branchId = args['branchId'] as String?;
      branchName = args['branchName'] as String?;
      clinicId = args['clinicId'] as String?;
      clinicName = args['clinicName'] as String?;
      assignmentId = args['assignmentId'] as String?;
      consultationFee = (args['consultationFee'] as num?)?.toDouble();

      // Pre-fill phone لو موجود
      final user = context.read<AuthCubit>().currentUser;
      phoneController.text = user?.phone ?? '';
    }
  }

  @override
  void dispose() {
    phoneController.dispose();
    notesController.dispose();
    super.dispose();
  }

  String _getArabicDate(String dateStr) {
    if (dateStr.isEmpty) {
      return "";
    }

    try {
      final d = DateTime.parse(dateStr);

      const months = [
        'يناير', 'فبراير', 'مارس', 'أبريل',
        'مايو', 'يونيو', 'يوليو', 'أغسطس',
        'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
      ];

      const days = [
        'الاثنين', 'الثلاثاء', 'الأربعاء',
        'الخميس', 'الجمعة', 'السبت', 'الأحد'
      ];

      return "${days[d.weekday - 1]} ${d.day} ${months[d.month - 1]}";

    } catch (e) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthCubit>().currentUser;

    return BlocListener<AppointmentCubit, AppointmentState>(
      listener: (context, state) {
        // ← لو الحجز خلص مش بنسمع أي states تانية
        if (_bookingDone) return;

        if (state is! AppointmentLoading) {
          DialogUtils.hideLoading(context);
        }

        if (state is AppointmentLoading) {
          DialogUtils.showLoading(
            context: context,
            message: "جاري حجز الموعد...",
          );
          return;
        }

        if (state is AppointmentBooked) {
          _bookingDone = true; // ← وقف الـ Listener
          if (!context.mounted) return;

          showDialog(
            context: context,
            useRootNavigator: true,
            barrierDismissible: false,
            builder: (dialogContext) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusXL)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 70, height: 70,
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.check,
                        color: Colors.white, size: AppSizes.iconXL),
                  ),
                  AppSpacing.hLG,
                  Text("تم حجزك بنجاح! 🎉",
                      style: TextStyle(
                        fontSize: AppSizes.xl,
                        fontWeight: FontWeight.bold,
                      )),
                  AppSpacing.hSM,
                  Text(
                    "د. ${doctor.name ?? ''}\n$date - $time",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.grey, fontSize: AppSizes.md),
                  ),
                  AppSpacing.hXL,
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.of(dialogContext,
                                rootNavigator: true).pop();
                            if (context.mounted) {
                              Navigator.of(context)
                                  .pushNamedAndRemoveUntil(
                                  PatientHomeScreen.route,
                                      (r) => false);
                            }
                          },
                          child: Text("الرئيسية"),
                        ),
                      ),
                      AppSpacing.wSM,
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green),
                          onPressed: () {
                            Navigator.of(dialogContext,
                                rootNavigator: true).pop();
                            if (context.mounted) {
                              Navigator.of(context)
                                  .pushNamedAndRemoveUntil(
                                  PatientAppointmentsScreen.route,
                                      (r) => false);
                            }
                          },
                          child: Text("مواعيدي",
                              style: TextStyle(
                                  color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }

        if (state is AppointmentError) {
          if (!context.mounted) return;
          DialogUtils.showMessage(
            context: context,
            message: state.message,
            title: "خطأ",
            posActionName: "حسناً",
          );
        }
      },
      child: SafeArea(
        child: Scaffold(
          backgroundColor: Colors.grey.shade100,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: IconThemeData(color: Colors.black),
            title: Text("تأكيد الحجز",
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: AppSizes.lg,
                )),
            centerTitle: false,
          ),
          body: SingleChildScrollView(
            child: Column(
              children: [
                // Doctor Info
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: EdgeInsets.all(AppSizes.spaceXL),
                  child: Column(
                    children: [
                      Container(
                        width: 80, height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.blueColor.withOpacity(0.1),
                          image: doctor.photoUrl != null
                              ? DecorationImage(
                              image: NetworkImage(doctor.photoUrl!),
                              fit: BoxFit.cover)
                              : null,
                        ),
                        child: doctor.photoUrl == null
                            ? Icon(Icons.medical_services_outlined,
                            color: AppColors.blueColor, size: AppSizes.iconXL)
                            : null,
                      ),
                      AppSpacing.hMD,
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                                text: "دكتور ",
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: AppSizes.lg,
                                )),
                            TextSpan(
                                text: doctor.name ?? '',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: AppSizes.xl,
                                  fontWeight: FontWeight.bold,
                                )),
                          ],
                        ),
                      ),
                      AppSpacing.hXS,
                      Text(doctor.specialization ?? '',
                          style: TextStyle(
                            color: AppColors.blueColor,
                            fontSize: AppSizes.md,
                          )),
                    ],
                  ),
                ),

                AppSpacing.hSM,

                // Patient Info Card
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // اسم المريض
                      _cardRow(
                        icon: Icons.person_outline,
                        label: "الاسم الكامل",
                        child: Text(
                            user?.name ?? '',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: AppSizes.md,
                            )),
                      ),
                      Divider(height: AppSizes.spaceLG),

                      // رقم التليفون
                      _cardRow(
                        icon: Icons.phone_outlined,
                        label: "رقم المحمول",
                        child: TextField(
                          controller: phoneController,
                          keyboardType: TextInputType.phone,
                          textAlign: TextAlign.right,
                          decoration: InputDecoration(
                            hintText: "01XXXXXXXXX",
                            hintStyle: TextStyle(color: Colors.grey),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: AppSizes.md,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                AppSpacing.hSM,

                // Appointment Details
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    children: [
                      _cardRow(
                        icon: Icons.calendar_today_outlined,
                        label: "",
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(time,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: AppSizes.lg,
                                )),
                            Text(_getArabicDate(date),
                                style: TextStyle(
                                    color: Colors.grey, fontSize: AppSizes.md)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                AppSpacing.hSM,

                // Notes
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text("الأعراض (اختياري)",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: AppSizes.md,
                          )),
                      AppSpacing.hSM,
                      TextField(
                        controller: notesController,
                        maxLines: 3,
                        textAlign: TextAlign.right,
                        decoration: InputDecoration(
                          hintText: "مثل الكحة وآلام الظهر وما إلى ذلك.",
                          hintStyle: TextStyle(
                              color: Colors.grey, fontSize: AppSizes.sm),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                              borderSide: BorderSide(
                                  color: Colors.grey.shade300)),
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 80),
              ],
            ),
          ),

          // Confirm Button
          bottomNavigationBar: Padding(
            padding: AppSpacing.cardPadding,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding: EdgeInsets.symmetric(vertical: AppSizes.spaceLG),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
              ),
              onPressed: () {
                if (phoneController.text.isEmpty) {
                  DialogUtils.showMessage(
                    context: context,
                    message: "من فضلك ادخل رقم المحمول",
                    title: "تنبيه",
                    posActionName: "حسناً",
                  );
                  return;
                }
                context.read<AppointmentCubit>().bookAppointment(
                  doctorId: doctor.uid,
                  doctorName: doctor.name ?? '',
                  doctorSpecialization: doctor.specialization ?? '',
                  date: date,
                  time: time,
                  patientPhone: phoneController.text,
                  notes: notesController.text,
                  organizationId: organizationId,
                  branchId: branchId,
                  branchName: branchName,
                  clinicId: clinicId,
                  clinicName: clinicName,
                  assignmentId: assignmentId,
                  consultationFee: consultationFee,
                );
              },
              child: Text("تأكيد الحجز",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: AppSizes.lg,
                    fontWeight: FontWeight.bold,
                  )),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cardRow({
    required IconData icon,
    required String label,
    required Widget child,
  }) {
    return Row(
      children: [
        Expanded(child: child),
        AppSpacing.wLG,
        Column(
          children: [
            Icon(icon, color: AppColors.blueColor, size: AppSizes.iconMD),
            if (label.isNotEmpty) ...[
              SizedBox(height: 2),
              Container(
                width: 2, height: AppSizes.spaceSM,
                color: Colors.red,
              ),
            ],
          ],
        ),
      ],
    );
  }

  void _showSuccessSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppSizes.radiusXXL))),
      builder: (_) => Padding(
        padding: EdgeInsets.all(AppSizes.spaceXX),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: AppColors.greenColor,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.check,
                  color: Colors.white, size: 50),
            ),
            AppSpacing.hXL,
            Text("تم حجزك بنجاح! 🎉",
                style: TextStyle(
                  fontSize: AppSizes.xl2,
                  fontWeight: FontWeight.bold,
                )),
            AppSpacing.hSM,
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                      text: "دكتور ",
                      style: TextStyle(
                          color: Colors.grey, fontSize: AppSizes.md)),
                  TextSpan(
                      text: doctor.name ?? '',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: AppSizes.md,
                      )),
                ],
              ),
            ),
            AppSpacing.hXL,
            Container(
              padding: AppSpacing.cardPadding,
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(AppSizes.radiusMD),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(time,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: AppSizes.lg,
                          )),
                      Text(_getArabicDate(date),
                          style: TextStyle(
                              color: Colors.grey, fontSize: AppSizes.md)),
                    ],
                  ),
                  AppSpacing.wMD,
                  Icon(Icons.calendar_today,
                      color: AppColors.blueColor),
                ],
              ),
            ),
            AppSpacing.hXX,
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: AppSizes.spaceLG),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                    ),
                    onPressed: () {
                      Navigator.popUntil(
                          context,
                              (route) => route.isFirst);
                    },
                    child: Text("الرئيسية"),
                  ),
                ),
                AppSpacing.wMD,
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.greenColor,
                      padding: EdgeInsets.symmetric(vertical: AppSizes.spaceLG),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                    ),
                    onPressed: () {
                      Navigator.popUntil(
                          context,
                          ModalRoute.withName(
                              PatientAppointmentsScreen.route));
                    },
                    child: Text("مواعيدي",
                        style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
            AppSpacing.hSM,
          ],
        ),
      ),
    );
  }
}
