// lib/Screens/appointments/book_appointment_screen.dart

import 'package:firebase_analytics/firebase_analytics.dart';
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
import '../utils/dialog_utils.dart';

class BookAppointmentScreen extends StatefulWidget {
  static const String route = "BookAppointmentScreen";

  const BookAppointmentScreen({super.key});

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'BookAppointmentScreen',
      screenClass: 'BookAppointmentScreen',
    );
  }

  final phoneController = TextEditingController();
  final otherPatientNameController = TextEditingController();
  final otherPatientPhoneController = TextEditingController();

  bool isForSelf = true;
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

      final args =
      ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;

      doctor = args['doctor'] as UserModel;
      date = (args['date'] as String?) ?? '';
      time = (args['time'] as String?) ?? '';

      organizationId = args['organizationId'] as String?;
      branchId = args['branchId'] as String?;
      branchName = args['branchName'] as String?;
      clinicId = args['clinicId'] as String?;
      clinicName = args['clinicName'] as String?;
      assignmentId = args['assignmentId'] as String?;
      consultationFee = ((args['consultationFee'] as num?)?.toDouble() ?? 0) > 0
          ? (args['consultationFee'] as num).toDouble()
          : ((doctor.consultationPrice ?? 0) > 0 ? doctor.consultationPrice : 150.0);

      // Pre-fill phone لو موجود
      final user = context.read<AuthCubit>().currentUser;
      phoneController.text = user?.phone ?? '';
    }
  }

  @override
  void dispose() {
    phoneController.dispose();
    otherPatientNameController.dispose();
    otherPatientPhoneController.dispose();
    super.dispose();
  }

  String _getArabicDate(String dateStr) {
    if (dateStr.isEmpty) {
      return "";
    }

    try {
      final d = DateTime.parse(dateStr);

      const months = [
        'يناير',
        'فبراير',
        'مارس',
        'أبريل',
        'مايو',
        'يونيو',
        'يوليو',
        'أغسطس',
        'سبتمبر',
        'أكتوبر',
        'نوفمبر',
        'ديسمبر',
      ];

      const days = [
        'الاثنين',
        'الثلاثاء',
        'الأربعاء',
        'الخميس',
        'الجمعة',
        'السبت',
        'الأحد',
      ];

      return "${days[d.weekday - 1]} ${d.day} ${months[d.month - 1]}";
    } catch (e) {
      return dateStr;
    }
  }

  /// يعرض Dialog نجاح الحجز.
  Future<void> _showBookingSuccessDialog() async {
    if (!mounted) return;

    final appointmentCubit = context.read<AppointmentCubit>();

    await showDialog(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      builder: (dialogContext) {
        final rootNavigator = Navigator.of(dialogContext, rootNavigator: true);

        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusXL),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: const BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check,
                  color: Colors.white,
                  size: AppSizes.iconXL,
                ),
              ),

              AppSpacing.hLG,

              Text(
                "تم حجزك بنجاح! 🎉",
                style: TextStyle(
                  fontSize: AppSizes.xl,
                  fontWeight: FontWeight.bold,
                ),
              ),

              AppSpacing.hSM,

              Text(
                "د. ${doctor.name ?? ''}\n$date - $time",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: AppSizes.md),
              ),

              AppSpacing.hXL,

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.blueColor,
                    padding: EdgeInsets.symmetric(vertical: AppSizes.spaceMD),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                    ),
                  ),
                  onPressed: () {
                    // إغلاق Success Dialog أولاً.
                    rootNavigator.pop();

                    // تحديث المواعيد بدون Loading.
                    appointmentCubit.getPatientAppointments(silent: true);

                    rootNavigator.pushNamedAndRemoveUntil(
                      PatientHomeScreen.route,
                          (route) => false,
                    );

                    rootNavigator.pushNamed(PatientAppointmentsScreen.route);
                  },
                  icon: const Icon(
                    Icons.assignment_outlined,
                    color: Colors.white,
                  ),
                  label: const Text(
                    "تعبئة ملخص قبل الكشف 📋",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              AppSpacing.hSM,

              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    // إغلاق Success Dialog.
                    rootNavigator.pop();

                    // تحديث المواعيد بدون Loading.
                    appointmentCubit.getPatientAppointments(silent: true);

                    // الرجوع للرئيسية فقط.
                    rootNavigator.pushNamedAndRemoveUntil(
                      PatientHomeScreen.route,
                          (route) => false,
                    );
                  },
                  child: const Text("الرئيسية"),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildChoiceChip({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusMD),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          vertical: AppSizes.spaceMD,
          horizontal: AppSizes.spaceMD,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.blueColor.withOpacity(0.1)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(AppSizes.radiusMD),
          border: Border.all(
            color: isSelected ? AppColors.blueColor : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? AppColors.blueColor : Colors.grey.shade600,
              size: AppSizes.iconSM,
            ),
            AppSpacing.wSM,
            Text(
              title,
              style: TextStyle(
                color: isSelected ? AppColors.blueColor : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: AppSizes.md,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthCubit>().currentUser;

    return BlocListener<AppointmentCubit, AppointmentState>(
      listener: (context, state) async {
        if (_bookingDone) return;

        if (state is AppointmentLoading) {
          if (!context.mounted) return;

          DialogUtils.showLoading(
            context: context,
            message: "جاري حجز الموعد...",
          );

          return;
        }

        if (state is AppointmentBooked) {
          _bookingDone = true;

          if (!context.mounted) return;

          DialogUtils.hideLoading(context);

          await Future<void>.delayed(const Duration(milliseconds: 100));

          if (!mounted) return;

          await _showBookingSuccessDialog();

          return;
        }

        if (state is AppointmentError) {
          if (!context.mounted) return;

          DialogUtils.hideLoading(context);

          await Future<void>.delayed(const Duration(milliseconds: 50));

          if (!context.mounted) return;

          DialogUtils.showMessage(
            context: context,
            message: state.message,
            title: "خطأ",
            posActionName: "حسناً",
          );

          return;
        }
      },
      child: SafeArea(
        child: Scaffold(
          backgroundColor: Colors.grey.shade100,

          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.black),
            title: Text(
              "تأكيد الحجز",
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: AppSizes.lg,
              ),
            ),
            centerTitle: false,
          ),

          body: SingleChildScrollView(
            child: Column(
              children: [
                // ======================================================
                // DOCTOR INFO
                // ======================================================
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: EdgeInsets.all(AppSizes.spaceXL),
                  child: Column(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.blueColor.withOpacity(0.1),
                          image: doctor.photoUrl != null
                              ? DecorationImage(
                            image: NetworkImage(doctor.photoUrl!),
                            fit: BoxFit.cover,
                          )
                              : null,
                        ),
                        child: doctor.photoUrl == null
                            ? Icon(
                          Icons.medical_services_outlined,
                          color: AppColors.blueColor,
                          size: AppSizes.iconXL,
                        )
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
                              ),
                            ),
                            TextSpan(
                              text: doctor.name ?? '',
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: AppSizes.xl,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),

                      AppSpacing.hXS,

                      Text(
                        doctor.specialization ?? '',
                        style: TextStyle(
                          color: AppColors.blueColor,
                          fontSize: AppSizes.md,
                        ),
                      ),
                    ],
                  ),
                ),

                AppSpacing.hSM,

                // ======================================================
                // BOOKING FOR SELECTOR (لنفسي / لشخص آخر)
                // ======================================================
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        "الحجز مخصص لـ:",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: AppSizes.md,
                        ),
                      ),

                      AppSpacing.hSM,

                      Row(
                        children: [
                          Expanded(
                            child: _buildChoiceChip(
                              title: "شخص آخر",
                              icon: Icons.people_outline,
                              isSelected: !isForSelf,
                              onTap: () {
                                setState(() {
                                  isForSelf = false;
                                });
                              },
                            ),
                          ),

                          AppSpacing.wMD,

                          Expanded(
                            child: _buildChoiceChip(
                              title: "لنفسي",
                              icon: Icons.person_outline,
                              isSelected: isForSelf,
                              onTap: () {
                                setState(() {
                                  isForSelf = true;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                AppSpacing.hSM,

                // ======================================================
                // PATIENT INFO CARD
                // ======================================================
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (isForSelf) ...[
                        // اسم المريض (صاحب الحساب)
                        _cardRow(
                          icon: Icons.person_outline,
                          label: "اسم المريض",
                          child: Text(
                            user?.name ?? '',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: AppSizes.md,
                            ),
                          ),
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
                            decoration: const InputDecoration(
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
                      ] else ...[
                        // اسم المريض الآخر
                        _cardRow(
                          icon: Icons.person_add_alt_1_outlined,
                          label: "اسم المريض",
                          child: TextField(
                            controller: otherPatientNameController,
                            keyboardType: TextInputType.name,
                            textAlign: TextAlign.right,
                            decoration: const InputDecoration(
                              hintText: "اسم المريض ثلاثي",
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

                        Divider(height: AppSizes.spaceLG),

                        // رقم المحمول للمريض الآخر / المرافق
                        _cardRow(
                          icon: Icons.phone_outlined,
                          label: "رقم المحمول",
                          child: TextField(
                            controller: otherPatientPhoneController,
                            keyboardType: TextInputType.phone,
                            textAlign: TextAlign.right,
                            decoration: const InputDecoration(
                              hintText: "رقم محمول المريض / المرافق",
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
                    ],
                  ),
                ),

                AppSpacing.hSM,

                // ======================================================
                // APPOINTMENT DETAILS
                // ======================================================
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
                            Text(
                              time,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: AppSizes.lg,
                              ),
                            ),
                            Text(
                              _getArabicDate(date),
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: AppSizes.md,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 80),
              ],
            ),
          ),

          // ============================================================
          // CONFIRM BUTTON
          // ============================================================
          bottomNavigationBar: Padding(
            padding: AppSpacing.cardPadding,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding: EdgeInsets.symmetric(vertical: AppSizes.spaceLG),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                ),
              ),
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();

                String finalPatientName = '';
                String finalPatientPhone = '';

                if (isForSelf) {
                  finalPatientPhone = phoneController.text.trim();
                  if (finalPatientPhone.isEmpty) {
                    DialogUtils.showMessage(
                      context: context,
                      message: "من فضلك ادخل رقم المحمول",
                      title: "تنبيه",
                      posActionName: "حسناً",
                    );
                    return;
                  }
                  finalPatientName = user?.name ?? '';
                } else {
                  finalPatientName = otherPatientNameController.text.trim();
                  if (finalPatientName.isEmpty) {
                    DialogUtils.showMessage(
                      context: context,
                      message: "من فضلك ادخل اسم المريض الكامل",
                      title: "تنبيه",
                      posActionName: "حسناً",
                    );
                    return;
                  }

                  finalPatientPhone = otherPatientPhoneController.text.trim();
                  if (finalPatientPhone.isEmpty) {
                    DialogUtils.showMessage(
                      context: context,
                      message: "من فضلك ادخل رقم المحمول للمريض أو المرافق",
                      title: "تنبيه",
                      posActionName: "حسناً",
                    );
                    return;
                  }
                }

                context.read<AppointmentCubit>().bookAppointment(
                  doctorId: doctor.uid,
                  doctorName: doctor.name ?? '',
                  doctorSpecialization: doctor.specialization ?? '',
                  date: date,
                  time: time,
                  patientName: finalPatientName,
                  patientPhone: finalPatientPhone,
                  isForSelf: isForSelf,
                  notes: isForSelf ? '' : 'حجز لشخص آخر',
                  organizationId: organizationId,
                  branchId: branchId,
                  branchName: branchName,
                  clinicId: clinicId,
                  clinicName: clinicName,
                  assignmentId: assignmentId,
                  consultationFee: consultationFee,
                );
              },
              child: Text(
                "تأكيد الحجز",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: AppSizes.lg,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ================================================================
  // CARD ROW
  // ================================================================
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
              const SizedBox(height: 2),

              Container(width: 2, height: AppSizes.spaceSM, color: Colors.red),
            ],
          ],
        ),
      ],
    );
  }
}
