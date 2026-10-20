// lib/Screens/organization/doctor_organization_invitations_screen.dart
//
// شاشة الدكتور لعرض دعوات المؤسسات المعلّقة وقبولها. عند القبول
// دلوقتي بناخد كمان التخصص ورقم النقابة (كانوا ناقصين قبل كده، فكان
// بروفايل الدكتور المؤسسي بيفضل فاضي منهم على عكس أي دكتور تاني).

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/organization/model/organization_model.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/organization/view_model/organization_state.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_home_screen.dart';
import 'package:shafy/widget/speialization_picker.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/dialog_utils.dart';

class DoctorOrganizationInvitationsScreen extends StatefulWidget {
  static const String route = "DoctorOrganizationInvitationsScreen";
  const DoctorOrganizationInvitationsScreen({super.key});

  @override
  State<DoctorOrganizationInvitationsScreen> createState() =>
      _DoctorOrganizationInvitationsScreenState();
}

class _DoctorOrganizationInvitationsScreenState
    extends State<DoctorOrganizationInvitationsScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'DoctorOrganizationInvitationsScreen',
      screenClass: 'DoctorOrganizationInvitationsScreen',
    );
    final knownEmail = context.read<AuthCubit>().currentUser?.email;
    context.read<OrganizationCubit>().getMyPendingInvitations(knownEmail: knownEmail);
  }

  static const _days = [
    {'code': 'SAT', 'label': 'سبت'},
    {'code': 'SUN', 'label': 'أحد'},
    {'code': 'MON', 'label': 'اتنين'},
    {'code': 'TUE', 'label': 'تلات'},
    {'code': 'WED', 'label': 'أربع'},
    {'code': 'THU', 'label': 'خميس'},
    {'code': 'FRI', 'label': 'جمعة'},
  ];

  void _showAcceptSheet(OrganizationInvitationModel inv) {
    final specializationController = TextEditingController();
    final licenseController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("بياناتك في ${inv.clinicName}",
                    style: AppStyles.semi16black),
                AppSpacing.hMD,

                Text("التخصص", style: TextStyle(color: Colors.grey.shade700)),
                AppSpacing.hSM,
                GestureDetector(
                  onTap: () {
                    SpecializationPicker.show(
                      context,
                      specializationController.text.isEmpty
                          ? null
                          : specializationController.text,
                          (String val) {
                        setSheetState(() => specializationController.text = val);
                      },
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.medical_services_outlined, color: Colors.grey.shade600),
                        AppSpacing.wMD,
                        Expanded(
                          child: Text(
                              specializationController.text.isEmpty
                                  ? "اختر التخصص"
                                  : specializationController.text,
                              style: TextStyle(
                                  color: specializationController.text.isEmpty
                                      ? Colors.grey.shade500
                                      : Colors.black)),
                        ),
                        Icon(Icons.arrow_drop_down, color: Colors.grey.shade600),
                      ],
                    ),
                  ),
                ),
                AppSpacing.hMD,
                TextField(
                  controller: licenseController,
                  keyboardType: TextInputType.text,
                  decoration: const InputDecoration(labelText: "رقم النقابة"),
                ),
                AppSpacing.hXL,
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.blueColor),
                    onPressed: () {
                      if (specializationController.text.trim().isEmpty ||
                          licenseController.text.trim().isEmpty) {
                        DialogUtils.showMessage(
                          context: context,
                          message: "من فضلك ادخل كل البيانات بشكل صحيح",
                          title: "تنبيه",
                          posActionName: "حسناً",
                        );
                        return;
                      }
                      Navigator.pop(context); // إغلاق الـ BottomSheet
                      
                      // إظهار نافذة التحميل
                      DialogUtils.showLoading(context: context, message: "جاري قبول الدعوة وتهيئة حسابك...");

                      context.read<OrganizationCubit>().acceptOrganizationInvitation(
                        invitationId: inv.id,
                        specialization: specializationController.text.trim(),
                        licenseNumber: licenseController.text.trim(),
                      );
                    },
                    child: const Text("قبول الدعوة والانضمام",
                        style: TextStyle(color: Colors.white)),
                  ),
                ),
                const SizedBox(height: 10),
                const Center(
                  child: Text(
                    "ملحوظة: يمكنك تحديد مواعيدك وأسعارك من 'جدول العمل' في القائمة الجانبية بعد الانضمام.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: AppColors.blueColor,
          iconTheme: const IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Text("دعوات المؤسسات", style: AppStyles.semi20white),
        ),
        body: BlocConsumer<OrganizationCubit, OrganizationState>(
          listener: (context, state) {
            if (state is OrganizationActionSuccess) {
              if (state.message.contains('قبول الدعوة')) {
                // نضمن مزامنة البيانات قبل الانتقال
                WidgetsBinding.instance.addPostFrameCallback((_) async {
                  if (!context.mounted) return;
                  
                  try {
                    // تحديث بيانات المستخدم في AuthCubit لضمان ظهور التخصص والاسم
                    await context.read<AuthCubit>().getCurrentUser();
                    
                    if (!context.mounted) return;
                    
                    // إخفاء التحميل بعد جاهزية البيانات
                    DialogUtils.hideLoading(context);

                    // إشعار بالنجاح
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("تم الانضمام بنجاح 🎉"), backgroundColor: Colors.green));

                    // الانتقال للهوم وتصفير المسار باستخدام Navigator الرئيسي
                    Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
                        DoctorHomeScreen.route, (r) => false);
                  } catch (e) {
                    debugPrint("Navigation Error: $e");
                    DialogUtils.hideLoading(context);
                    DialogUtils.showMessage(context: context, message: "حدث خطأ أثناء الانتقال، يرجى إعادة تشغيل التطبيق", title: "تنبيه");
                  }
                });
                return;
              }

              DialogUtils.hideLoading(context);
              ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(state.message), backgroundColor: Colors.green));
              context.read<OrganizationCubit>().getMyPendingInvitations();
            }
            
            if (state is OrganizationError) {
              DialogUtils.hideLoading(context);
              DialogUtils.showMessage(
                context: context,
                message: state.message,
                title: "خطأ",
                posActionName: "حسناً",
              );
            }
          },
          builder: (context, state) {
            if (state is OrganizationLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            final invitations = state is OrganizationInvitationsLoaded
                ? state.invitations
                : <OrganizationInvitationModel>[];

            if (invitations.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.mail_outline, size: 60, color: Colors.grey.shade300),
                    AppSpacing.hLG,
                    Text("لا توجد دعوات من مؤسسات حاليًا",
                        style: TextStyle(color: Colors.grey.shade500)),
                  ],
                ),
              );
            }

            return ListView(
              padding: AppSpacing.cardPadding,
              children: invitations.map((inv) => Container(
                margin: AppSpacing.cardMarginBottom,
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                  border: Border.all(color: AppColors.blueColor.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(inv.organizationName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text("${inv.branchName} — ${inv.clinicName}",
                        style: TextStyle(color: Colors.grey.shade600)),
                    AppSpacing.hMD,
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => context
                                .read<OrganizationCubit>()
                                .declineOrganizationInvitation(inv.id),
                            child: const Text("رفض"),
                          ),
                        ),
                        AppSpacing.wMD,
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.blueColor),
                            onPressed: () => _showAcceptSheet(inv),
                            child: const Text("قبول", style: TextStyle(color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              )).toList(),
            );
          },
        ),
      ),
    );
  }
}