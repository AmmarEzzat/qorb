// lib/Screens/organization/doctor_organization_invitations_screen.dart
//
// شاشة الدكتور لعرض دعوات المؤسسات المعلّقة وقبولها. الدعوة بتعرض شروط المؤسسة
// (سعر الكشف وأيام ومواعيد الشغل) قبل القبول، والدكتور مبيعدّلش فيها.
// عند القبول بناخد التخصص ورقم النقابة.

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_home_screen.dart';
import 'package:shafy/Screens/organization/widget/assignment_terms_form.dart';

import 'package:shafy/features/organization/model/organization_model.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/organization/view_model/organization_state.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/appoinment_format.dart';

import 'package:shafy/utils/dialog_utils.dart';
import 'package:shafy/widget/speialization_picker.dart';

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
    context
        .read<OrganizationCubit>()
        .getMyPendingInvitations(knownEmail: knownEmail);
  }

  // ───────────────────────── شروط المؤسسة ─────────────────────────
  Widget _termsBox(OrganizationInvitationModel inv) {
    final hasTerms = inv.consultationFee > 0 || inv.workingDays.isNotEmpty;

    if (!hasTerms) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          'المؤسسة هتحدد سعر الكشف والمواعيد بعد انضمامك.',
          style: TextStyle(color: Colors.grey.shade700, fontSize: 12.5),
        ),
      );
    }

    final days = kWeekDays
        .where((d) => inv.workingDays.contains(d.key))
        .map((d) => d.value)
        .join(' · ');

    Widget row(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.blueColor),
          const SizedBox(width: 8),
          Expanded(
              child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      decoration: BoxDecoration(
        color: AppColors.blueColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.blueColor.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('شروط المؤسسة',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
          const SizedBox(height: 8),
          if (inv.consultationFee > 0)
            row(Icons.payments_outlined,
                'سعر الكشف: ${inv.consultationFee.toStringAsFixed(0)} جنيه'
                    '${inv.followUpFee > 0 ? ' • مراجعة ${inv.followUpFee.toStringAsFixed(0)}' : ''}'),
          if (days.isNotEmpty) row(Icons.calendar_today_outlined, days),
          if (inv.startTime.isNotEmpty && inv.endTime.isNotEmpty)
            row(Icons.access_time,
                'من ${formatTimeAr(inv.startTime)} إلى ${formatTimeAr(inv.endTime)}'
                    ' • كشف كل ${inv.appointmentDuration} دقيقة'),
        ],
      ),
    );
  }

  // ───────────────────────── Accept sheet ─────────────────────────
  void _showAcceptSheet(OrganizationInvitationModel inv) {
    final specializationController = TextEditingController();
    final licenseController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("بياناتك في ${inv.clinicName}",
                    style: AppStyles.semi16black),
                const SizedBox(height: 12),
                _termsBox(inv),
                const SizedBox(height: 16),
                Text("التخصص", style: TextStyle(color: Colors.grey.shade700)),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () {
                    SpecializationPicker.show(
                      context,
                      specializationController.text.isEmpty
                          ? null
                          : specializationController.text,
                          (String val) {
                        setSheetState(
                                () => specializationController.text = val);
                      },
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 14),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.medical_services_outlined,
                            color: Colors.grey.shade600),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            specializationController.text.isEmpty
                                ? "اختر التخصص"
                                : specializationController.text,
                            style: TextStyle(
                                color: specializationController.text.isEmpty
                                    ? Colors.grey.shade500
                                    : Colors.black),
                          ),
                        ),
                        Icon(Icons.arrow_drop_down,
                            color: Colors.grey.shade600),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: licenseController,
                  keyboardType: TextInputType.text,
                  decoration: const InputDecoration(labelText: "رقم النقابة"),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.blueColor,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))),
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
                      Navigator.pop(context);

                      DialogUtils.showLoading(
                          context: context,
                          message: "جاري قبول الدعوة وتهيئة حسابك...");

                      context
                          .read<OrganizationCubit>()
                          .acceptOrganizationInvitation(
                        invitationId: inv.id,
                        specialization:
                        specializationController.text.trim(),
                        licenseNumber: licenseController.text.trim(),
                      );
                    },
                    child: const Text("قبول الدعوة والانضمام",
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(height: 10),
                const Center(
                  child: Text(
                    "سعر الكشف وأيام ومواعيد الشغل بتحددها المؤسسة، ومتتعدلش من حسابك.",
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

  // ───────────────────────── Build ─────────────────────────
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6F8),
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
                WidgetsBinding.instance.addPostFrameCallback((_) async {
                  if (!context.mounted) return;

                  try {
                    // تحديث بيانات المستخدم قبل الانتقال لضمان ظهور التخصص والاسم
                    await context.read<AuthCubit>().getCurrentUser();
                    if (!context.mounted) return;

                    DialogUtils.hideLoading(context);

                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text("تم الانضمام بنجاح 🎉"),
                        backgroundColor: Colors.green));

                    Navigator.of(context, rootNavigator: true)
                        .pushNamedAndRemoveUntil(
                        DoctorHomeScreen.route, (r) => false);
                  } catch (e) {
                    debugPrint("Navigation Error: $e");
                    if (!context.mounted) return;
                    DialogUtils.hideLoading(context);
                    DialogUtils.showMessage(
                        context: context,
                        message: "حدث خطأ أثناء الانتقال، يرجى إعادة تشغيل التطبيق",
                        title: "تنبيه");
                  }
                });
                return;
              }

              DialogUtils.hideLoading(context);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(state.message), backgroundColor: Colors.green));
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
                    Icon(Icons.mail_outline,
                        size: 60, color: Colors.grey.shade300),
                    const SizedBox(height: 14),
                    Text("لا توجد دعوات من مؤسسات حاليًا",
                        style: TextStyle(color: Colors.grey.shade500)),
                  ],
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final inv in invitations)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                          color: AppColors.blueColor.withValues(alpha: 0.2)),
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
                        Text(inv.organizationName,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                        Text("${inv.branchName} — ${inv.clinicName}",
                            style: TextStyle(color: Colors.grey.shade600)),
                        const SizedBox(height: 12),
                        _termsBox(inv),
                        const SizedBox(height: 12),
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
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.blueColor,
                                    elevation: 0),
                                onPressed: () => _showAcceptSheet(inv),
                                child: const Text("قبول",
                                    style: TextStyle(color: Colors.white)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}