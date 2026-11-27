

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/clinics/clinic_scope_picker.dart';
import 'package:shafy/features/assistant/model/assistnt_model.dart';
import 'package:shafy/features/assistant/view_model/assistant_cupit.dart';
import 'package:shafy/features/clinics/model/doctor_clinic_model.dart';
import 'package:shafy/features/clinics/view_model/clinics_cubit.dart'
    show fetchDoctorClinics;
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';

import '../../utils/Colors.dart';
import '../../utils/app_Styles.dart';
import '../../utils/dialog_utils.dart';

class AddAssistantScreen extends StatefulWidget {
  static const String route = "AddAssistantScreen";
  const AddAssistantScreen({super.key});

  @override
  State<AddAssistantScreen> createState() =>
      _AddAssistantScreenState();
}

class _AddAssistantScreenState extends State<AddAssistantScreen> {

  List<DoctorClinicModel> _clinics = [];
  Set<String> _clinicIds = {}; // فاضي = كل العيادات

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'AddAssistantScreen',
      screenClass: 'AddAssistantScreen',
    );
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      fetchDoctorClinics(uid).then((c) {
        if (mounted) setState(() => _clinics = c);
      });
    }
  }

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();

  bool _viewAppointments = true;
  bool _manageAppointments = true;
  bool _manageWaitingList = true;
  bool _viewMedicalRecords = false; // مقفول
  bool _editClinicSettings = false; // مقفول

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;

    return
      BlocListener<AssistantCubit, AssistantState>(
        listener: (context, state) {
          if (state is AssistantLoading) {
            DialogUtils.showLoading(
              context: context,
              message: "جاري إضافة الأسيستنت...",
            );
          } else {
            DialogUtils.hideLoading(context);
          }

          if (state is AssistantAdded) {
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (dialogContext) => AlertDialog(
                title: Text("✅ تم"),
                content: Text(
                    "تم إضافة الأسيستنت بنجاح\n"
                        "سيحتاج للتسجيل في التطبيق بنفس الإيميل"),
                actions: [
                  ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.blueColor),
                      onPressed: () {
                        Navigator.pop(dialogContext);
                        Navigator.pop(context);
                      },
                      child: Text("حسناً",
                          style: TextStyle(color: Colors.white))),
                ],
              ),
            );
          }

          if (state is AssistantError) {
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
            backgroundColor: AppColors.blueColor,
            iconTheme: IconThemeData(color: Colors.white),
            centerTitle: true,
            title: Column(
              children: [
                Text("Add Assistant", style: AppStyles.semi20white),
                Text("إضافة أسيستنت", style: AppStyles.w800white),
              ],
            ),
          ),
          body: SingleChildScrollView(
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Basic Info
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionTitle("بيانات الأسيستنت",
                          Icons.person_outline, AppColors.blueColor),
                      TextField(
                        controller: nameController,
                        keyboardType: TextInputType.name,
                        decoration: InputDecoration(
                          labelText: "الاسم الكامل",
                          prefixIcon: Icon(Icons.person_outline),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                        ),
                      ),
                      AppSpacing.hMD,
                      TextField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: "الإيميل",
                          
                          hintText: "سيستخدمه للتسجيل في التطبيق",
                          prefixIcon: Icon(Icons.email_outlined),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                        ),
                      ),
                      AppSpacing.hMD,
                      TextField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: "رقم المحمول",
                          prefixIcon: Icon(Icons.phone_outlined),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                        ),
                      ),
                    ],
                  ),
                ),

                AppSpacing.hLG,

                // Permissions
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionTitle("الصلاحيات",
                          Icons.security_outlined, AppColors.blueColor),

                      // Active Permissions
                      _permissionTile(
                        title: "عرض المواعيد",
                        subtitle: "جدول اليوم والمرضى الحاجزين",
                        icon: Icons.calendar_today_outlined,
                        value: _viewAppointments,
                        enabled: true,
                        onChanged: (val) => setState(
                                () => _viewAppointments = val),
                      ),
                      _permissionTile(
                        title: "إدارة المواعيد",
                        subtitle: "تأكيد وإلغاء وتعديل الحجوزات",
                        icon: Icons.edit_calendar_outlined,
                        value: _manageAppointments,
                        enabled: true,
                        onChanged: (val) => setState(
                                () => _manageAppointments = val),
                      ),
                      _permissionTile(
                        title: "إدارة قائمة الانتظار",
                        subtitle: "ترتيب المرضى وتحديث الحالات",
                        icon: Icons.queue_outlined,
                        value: _manageWaitingList,
                        enabled: true,
                        onChanged: (val) => setState(
                                () => _manageWaitingList = val),
                      ),

                      Divider(height: AppSizes.spaceXX),

                      // Locked Permissions
                      Text("قريباً 🔒",
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: AppSizes.sm,
                            fontWeight: FontWeight.bold,
                          )),
                      AppSpacing.hSM,
                      _permissionTile(
                        title: "عرض الملفات الطبية",
                        subtitle: "التشخيص والروشتات والملاحظات",
                        icon: Icons.medical_information_outlined,
                        value: false,
                        enabled: false, // مقفول
                        onChanged: (_) {},
                      ),
                      _permissionTile(
                        title: "إعدادات العيادة",
                        subtitle: "تعديل جدول العمل والأسعار",
                        icon: Icons.settings_outlined,
                        value: false,
                        enabled: false, // مقفول
                        onChanged: (_) {},
                      ),
                    ],
                  ),
                ),

                AppSpacing.hXX,

                if (_clinics.length > 1) ...[
                  _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle("العيادات",
                            Icons.local_hospital_outlined, AppColors.blueColor),
                        ClinicScopePicker(
                          clinics: _clinics,
                          selectedIds: _clinicIds,
                          onChanged: (v) => setState(() => _clinicIds = v),
                        ),
                      ],
                    ),
                  ),
                  AppSpacing.hLG,
                ],

                // Note
                Container(
                  padding: AppSpacing.cardPaddingSM,
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                    border: Border.all(
                        color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          color: AppColors.blueColor, size: AppSizes.iconSM),
                      AppSpacing.wSM,
                      Expanded(
                          child: Text(
                              "سيحتاج الأسيستنت للتسجيل في التطبيق "
                                  "بنفس الإيميل المدخل، ثم يدخل كود الربط.",
                              style: TextStyle(
                                color: AppColors.blueColor,
                                fontSize: AppSizes.sm,
                              ))),
                    ],
                  ),
                ),

                AppSpacing.hXX,

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.blueColor,
                      padding: EdgeInsets.symmetric(vertical: AppSizes.spaceLG),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                    ),
                    onPressed: () {
                      if (nameController.text.isEmpty ||
                          emailController.text.isEmpty) {
                        DialogUtils.showMessage(
                          context: context,
                          message: "من فضلك ادخل الاسم والإيميل",
                          title: "تنبيه",
                          posActionName: "حسناً",
                        );
                        return;
                      }
                      context.read<AssistantCubit>().addAssistant(
                        name: nameController.text.trim(),
                        email: emailController.text.trim(),
                        phone: phoneController.text.trim(),
                        assignedClinicIds: _clinicIds.toList(),
                        permissions: AssistantPermissions(
                          viewAppointments: _viewAppointments,
                          manageAppointments: _manageAppointments,
                          manageWaitingList: _manageWaitingList,
                        ),
                      );
                    },
                    child: Text("إضافة الأسيستنت",
                        style: TextStyle(
                            color: Colors.white, fontSize: AppSizes.lg)),
                  ),
                ),
                AppSpacing.hXL,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _permissionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required bool enabled,
    required Function(bool) onChanged,
  }) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.5,
      child: Container(
        margin: EdgeInsets.only(bottom: AppSizes.spaceSM),
        padding: AppSpacing.cardPaddingSM,
        decoration: BoxDecoration(
          color: value && enabled
              ? AppColors.blueColor.withOpacity(0.05)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(AppSizes.radiusMD),
          border: Border.all(
              color: value && enabled
                  ? AppColors.blueColor.withOpacity(0.3)
                  : Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Icon(icon,
                color: value && enabled
                    ? AppColors.blueColor : Colors.grey,
                size: AppSizes.iconMD),
            AppSpacing.wMD,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: AppSizes.md,
                        color: enabled ? Colors.black : Colors.grey,
                      )),
                  Text(subtitle,
                      style: TextStyle(
                          color: Colors.grey, fontSize: AppSizes.xs)),
                ],
              ),
            ),
            enabled
                ? Switch(
              value: value,
              activeColor: AppColors.blueColor,
              onChanged: onChanged,
            )
                : Icon(Icons.lock_outline,
                color: Colors.grey, size: AppSizes.iconSM),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(
      String title, IconData icon, Color color) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppSizes.spaceLG),
      child: Row(
        children: [
          Icon(icon, color: color, size: AppSizes.iconMD),
          AppSpacing.wSM,
          Text(title,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: AppSizes.lg, color: color)),
        ],
      ),
    );
  }
}
