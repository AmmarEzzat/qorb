import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shafy/Screens/auth/application_review_screen.dart';
import 'package:shafy/core/storage/cloudinary_service.dart';
import 'package:shafy/features/auth/Register/register_screen.dart';
import 'package:shafy/features/auth/login/login_screen.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/auth_state.dart';

import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/dialog_utils.dart';
import 'package:shafy/utils/locale_provider.dart';
import 'package:shafy/widget/custom_elevated_button.dart';

class DoctorProfileScreen extends StatefulWidget {
  static const String route = "DoctorProfileScreen";
  const DoctorProfileScreen({super.key});

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  File? _localPhoto;
  bool _uploadingPhoto = false;
  final summaryController = TextEditingController();
  final addressController = TextEditingController();
  final priceController = TextEditingController();
  bool _editingSummary = false;
  bool _editingClinic = false;

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'DoctorProfileScreen',
      screenClass: 'DoctorProfileScreen',
    );
    final user = context.read<AuthCubit>().currentUser;
    summaryController.text = user?.summary ?? '';
    addressController.text = user?.clinicAddress ?? '';
    priceController.text = user?.consultationPrice?.toStringAsFixed(0) ?? '';
  }

  @override
  void dispose() {
    summaryController.dispose();
    addressController.dispose();
    priceController.dispose();
    super.dispose();
  }


  Future<void> _pickPhoto() async {
    try {
      final authCubit = context.read<AuthCubit>();
      if (kIsWeb) {
        // ← على Web استخدم طريقة مختلفة
        final picker = ImagePicker();
        final picked = await picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 70,
          maxWidth: 500,
        );
        if (picked == null) return;

        // على Web الـ File مش بيشتغل بنفس الطريقة
        // لازم نستخدم bytes
        final bytes = await picked.readAsBytes();

        setState(() => _uploadingPhoto = true);


        final url = await CloudinaryService.uploadImageBytes(
            bytes, picked.name);

        if (url != null && mounted) {
          await authCubit.updatePhotoUrl(url);
        }
      } else {
        // ← على Mobile عادي
        final picker = ImagePicker();
        final picked = await picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 70,
          maxWidth: 500,
        );
        if (picked == null) return;

        setState(() {
          _localPhoto = File(picked.path);
          _uploadingPhoto = true;
        });

        await authCubit.uploadProfilePhoto(File(picked.path));
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthError) {
          DialogUtils.showMessage(
            context: context,
            message: state.message,
            title: "خطأ",
            posActionName: "حسناً",
          );
        }
      },
      builder: (context, state) {
        final user = context.read<AuthCubit>().currentUser;
        final photoUrl = user?.photoUrl;

        return SafeArea(
          child: Scaffold(
            backgroundColor: Colors.grey.shade100,
            appBar: AppBar(
              backgroundColor: AppColors.blueColor,
              iconTheme: IconThemeData(color: Colors.white),
              centerTitle: true,
              title: Column(
                children: [
                  Text("Profile", style: AppStyles.semi20white),
                  const Text("الملف الشخصي", style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold
                  )),
                ],
              ),
            ),
            body: (state is AuthLoading && !_uploadingPhoto)
                ? Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    child: Column(
                      children: [
                        // Header
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(vertical: AppSizes.spaceXX),
                          decoration: BoxDecoration(
                            color: AppColors.blueColor,
                            borderRadius: BorderRadius.only(
                              bottomLeft: Radius.circular(AppSizes.radiusXXL),
                              bottomRight: Radius.circular(AppSizes.radiusXXL),
                            ),
                          ),
                          child: Column(
                            children: [
                              // Photo
                              GestureDetector(
                                onTap: _uploadingPhoto ? null : _pickPhoto,
                                child: Stack(
                                  children: [
                                    CircleAvatar(
                                      radius: AppSizes.avatarLG,
                                      backgroundColor: Colors.white,
                                      child: ClipOval(
                                        child: _localPhoto != null
                                            ? Image.file(_localPhoto!,
                                                width: AppSizes.avatarLG * 2,
                                                height: AppSizes.avatarLG * 2,
                                                fit: BoxFit.cover)
                                            : photoUrl != null
                                                ? Image.network(photoUrl,
                                                    width: AppSizes.avatarLG * 2,
                                                    height: AppSizes.avatarLG * 2,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (ctx, _, __) =>
                                                        Icon(Icons.medical_services_outlined,
                                                            color: AppColors.blueColor,
                                                            size: 50))
                                                : Icon(Icons.medical_services_outlined,
                                                    color: AppColors.blueColor,
                                                    size: 50),
                                      ),
                                    ),
                                    if (_uploadingPhoto)
                                      Positioned.fill(
                                        child: CircleAvatar(
                                          radius: AppSizes.avatarLG,
                                          backgroundColor: Colors.black45,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      ),
                                    if (!_uploadingPhoto)
                                    Positioned(
                                      bottom: 0,
                                      right: 0,
                                      child: Container(
                                        padding: EdgeInsets.all(AppSizes.spaceXS),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: AppColors.blueColor,
                                            width: 2,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.camera_alt,
                                          color: AppColors.blueColor,
                                          size: AppSizes.sm,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(height: AppSizes.h(1.5)),
                              Text(
                                "Dr. ${user?.name ?? ''}",
                                style: AppStyles.semi20white,
                              ),
                              Text(
                                "د. ${user?.name ?? ''}",
                                style: AppStyles.w800white,
                              ),
                              SizedBox(height: AppSizes.h(1)),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: AppSizes.spaceMD,
                                  vertical: AppSizes.spaceXS,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(AppSizes.radiusXL),
                                ),
                                child: Text(
                                  user?.specialization ?? '',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: AppSizes.md,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: AppSizes.h(2)),

                        Padding(
                          padding: AppSpacing.screenPadding,
                          child: Column(
                            children: [
                              // Subscription Status & Renewal Banner (Realtime Stream)
                              // Only when a real subscription end date exists (no fake +30 days).
                              if (user != null && (user.role.toLowerCase() == 'doctor') && (user.organizationId == null || user.organizationId!.isEmpty)) ...[
                                StreamBuilder<DocumentSnapshot>(
                                  stream: FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(user.uid)
                                      .snapshots(),
                                  builder: (context, userSnap) {
                                    final uData = userSnap.data?.data() as Map<String, dynamic>? ?? {};
                                    final planName = uData['selectedPlanName'] ?? user.selectedPlanName;
                                    final subEndDate = (uData['subscriptionEndDate'] as Timestamp?)?.toDate() ?? user.subscriptionEndDate;

                                    // No fake +30-day fallback: banner only with a real end date.
                                    if (subEndDate == null) {
                                      return const SizedBox.shrink();
                                    }

                                    final displayPlan = (planName == null || planName.toString().isEmpty)
                                        ? 'الباقة الأساسية'
                                        : planName.toString();
                                    final diffDays = subEndDate.difference(DateTime.now()).inDays;
                                    final remainingDays = diffDays > 0 ? diffDays : 0;

                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 16),
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: Colors.teal.shade50,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: Colors.teal.shade200),
                                      ),
                                      child: Column(
                                        children: [
                                          Row(
                                            children: [
                                              const Icon(Icons.star_outline, color: Colors.teal, size: 24),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      "الباقة: $displayPlan",
                                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.teal),
                                                    ),
                                                    Text(
                                                      remainingDays > 0
                                                          ? "باقي $remainingDays يوماً على نهاية الاشتراك ⏳"
                                                          : "انتهى الاشتراك — يرجى التجديد ⚠️",
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color: remainingDays > 0
                                                            ? Colors.teal.shade900
                                                            : Colors.red.shade800,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          SizedBox(
                                            width: double.infinity,
                                            child: ElevatedButton.icon(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: AppColors.blueColor,
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                padding: const EdgeInsets.symmetric(vertical: 10),
                                              ),
                                              onPressed: () async {
                                                await Navigator.pushNamed(context, ApplicationReviewScreen.route);
                                                if (context.mounted) {
                                                  context.read<AuthCubit>().getCurrentUser();
                                                }
                                              },
                                              icon: const Icon(Icons.refresh, color: Colors.white, size: 16),
                                              label: const Text("تجديد الاشتراك / اختيار باقة جديدة ⚡",
                                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ],
                              // Info Cards
                              _infoCard(
                                icon: Icons.email_outlined,
                                label: "Email",
                                value: user?.email ?? '',
                              ),
                              _infoCard(
                                icon: Icons.medical_services_outlined,
                                label: "Specialization",
                                value: user?.specialization ?? '',
                              ),
                              _infoCard(
                                icon: Icons.badge_outlined,
                                label: "License",
                                value: user?.licenseNumber ?? '',
                              ),
                              _infoCard(
                                icon: Icons.verified_outlined,
                                label: "Status",
                                value: (user?.isVerified ?? false)
                                    ? "Verified ✅"
                                    : "Pending ⏳",
                              ),
                             _infoCard(
                                icon: Icons.language_outlined,
                                label: l10n.language,
                                value: context.watch<LocaleProvider>().isArabic
                                    ? "العربية 🇪🇬"
                                    : "English 🇬🇧",
                                onTap: () => context.read<LocaleProvider>().toggleLocale(),
                              ),
                              AppSpacing.hMD,

                              // Summary Card
                              _editableCard(
                                title: "نبذة عني",
                                icon: Icons.info_outline,
                                isEditing: _editingSummary,
                                onEdit: () =>
                                    setState(() => _editingSummary = true),
                                onCancel: () =>
                                    setState(() => _editingSummary = false),
                                onSave: () async {
                                  await context.read<AuthCubit>().updateSummary(
                                    summaryController.text,
                                  );
                                  setState(() => _editingSummary = false);
                                },
                                displayChild: Text(
                                  user?.summary?.isNotEmpty == true
                                      ? user!.summary!
                                      : "اضغط تعديل لإضافة نبذة عنك",
                                  style: TextStyle(
                                    color: user?.summary?.isNotEmpty == true
                                        ? Colors.black87
                                        : Colors.grey,
                                    fontSize: AppSizes.md,
                                    height: 1.5,
                                  ),
                                ),
                                editChild: TextField(
                                  controller: summaryController,
                                  maxLines: 4,
                                  keyboardType: TextInputType.multiline,
                                  decoration: InputDecoration(
                                    hintText: "اكتب نبذة عنك...",
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                                    ),
                                  ),
                                ),
                              ),

                              AppSpacing.hMD,

                              // Clinic Card
                              _editableCard(
                                title: "العيادة",
                                icon: Icons.local_hospital_outlined,
                                isEditing: _editingClinic,
                                onEdit: () =>
                                    setState(() => _editingClinic = true),
                                onCancel: () =>
                                    setState(() => _editingClinic = false),
                                onSave: () async {
                                  await context
                                      .read<AuthCubit>()
                                      .updateClinicInfo(
                                        address: addressController.text,
                                        price:
                                            double.tryParse(
                                              priceController.text,
                                            ) ??
                                            0,
                                      );
                                  setState(() => _editingClinic = false);
                                },
                                displayChild: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.location_on,
                                          size: AppSizes.xs,
                                          color: Colors.grey,
                                        ),
                                        AppSpacing.wXS,
                                        Expanded(
                                          child: Text(
                                            user?.clinicAddress?.isNotEmpty ==
                                                    true
                                                ? user!.clinicAddress!
                                                : "لم يتم إضافة العنوان",
                                            style: TextStyle(
                                              color:
                                                  user
                                                          ?.clinicAddress
                                                          ?.isNotEmpty ==
                                                      true
                                                  ? Colors.black87
                                                  : Colors.grey,
                                              fontSize: AppSizes.md,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    AppSpacing.hSM,
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.payments_outlined,
                                          size: AppSizes.xs,
                                          color: Colors.grey,
                                        ),
                                        AppSpacing.wXS,
                                        Text(
                                          user?.consultationPrice != null &&
                                                  user!.consultationPrice! > 0
                                              ? "سعر الكشف: "
                                                    "${user.consultationPrice!.toStringAsFixed(0)} جنيه"
                                              : "لم يتم تحديد السعر",
                                          style: TextStyle(
                                            color:
                                                user?.consultationPrice !=
                                                        null &&
                                                    user!.consultationPrice! > 0
                                                ? AppColors.greenColor
                                                : Colors.grey,
                                            fontSize: AppSizes.md,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                editChild: Column(
                                  children: [
                                    TextField(
                                      controller: addressController,
                                      keyboardType: TextInputType.streetAddress,
                                      decoration: InputDecoration(
                                        labelText: "عنوان العيادة",
                                        hintText:
                                            "مثال: ١٥ شارع التحرير، الدقي",
                                        prefixIcon: Icon(
                                          Icons.location_on_outlined,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            AppSizes.radiusMD,
                                          ),
                                        ),
                                      ),
                                    ),
                                    AppSpacing.hMD,
                                    TextField(
                                      controller: priceController,
                                      keyboardType: TextInputType.number,
                                      decoration: InputDecoration(
                                        labelText: "سعر الكشف",
                                        hintText: "مثال: 300",
                                        prefixIcon: Icon(
                                          Icons.payments_outlined,
                                        ),
                                        suffixText: l10n.egp,
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            AppSizes.radiusMD,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(height: AppSizes.h(4)),

                              CustomElevatedButton(
                                colorborder: AppColors.whiteColor,
                                text: l10n.logout,
                                backgroundColor: Colors.red,
                          onbuttonClicked: () async {
                            await context.read<AuthCubit>().logout();
                            if (context.mounted) {
                              Navigator.pushNamedAndRemoveUntil(
                                  context,
                                  LoginScreen.route,
                                  (route) => false);
                            }
                          },
                        ),

                              SizedBox(height: AppSizes.h(1.5)),

                              TextButton(
                                onPressed: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('حذف الحساب'),
                                      content: const Text(
                                        'سيتم أرشفة حسابك مع سبب الحذف، وحذف تسجيل الدخول حتى تتمكن من إنشاء حساب جديد بنفس البريد إن رغبت.',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, false),
                                          child: Text(l10n.cancel),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, true),
                                          child: Text(
                                            l10n.delete,
                                            style: const TextStyle(
                                                color: Colors.red),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirm != true || !context.mounted) {
                                    return;
                                  }

                                  await context
                                      .read<AuthCubit>()
                                      .deleteOwnAccount(
                                        reason:
                                            'حذف الحساب بطلب من المستخدم',
                                      );
                                  if (!context.mounted) return;
                                  Navigator.pushNamedAndRemoveUntil(
                                    context,
                                    RegisterScreen.route,
                                    (route) => false,
                                  );
                                },
                                child: const Text(
                                  'حذف الحساب نهائياً',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: AppSizes.h(5)),
                      ],
                    ),
                  ),
          ),
        );
      },
    );
  }

  Widget _infoCard({
    required IconData icon,
    required String label,
    required String value,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,

      child: Container(
        margin: EdgeInsets.only(bottom: AppSizes.spaceMD),
        padding: EdgeInsets.all(AppSizes.md),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppSizes.radiusMD),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(AppSizes.spaceSM),
              decoration: BoxDecoration(
                color: AppColors.blueColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppSizes.radiusSM),
              ),
              child: Icon(icon, color: AppColors.blueColor, size: AppSizes.iconSM),
            ),
            AppSpacing.wMD,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(color: Colors.grey, fontSize: AppSizes.xs)),
                  Text(
                    value,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.md),
                  ),
                ],
              ),

            ),
            if (onTap != null)
              Icon(Icons.arrow_forward_ios,
                  size: AppSizes.xs, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _editableCard({
    required String title,
    required IconData icon,
    required bool isEditing,
    required VoidCallback onEdit,
    required VoidCallback onCancel,
    required Future<void> Function() onSave,
    required Widget displayChild,
    required Widget editChild,
  }) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMD),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, color: AppColors.blueColor, size: AppSizes.iconSM),
                  AppSpacing.wSM,
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: AppSizes.md,
                      color: AppColors.blueColor,
                    ),
                  ),
                ],
              ),
              isEditing
                  ? Row(
                      children: [
                        TextButton(
                          onPressed: onCancel,
                          child: Text(
                            "إلغاء",
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.blueColor,
                            padding: EdgeInsets.symmetric(
                              horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceXS,
                            ),
                            minimumSize: Size(0, 0),
                          ),
                          onPressed: onSave,
                          child: Text(
                            "حفظ",
                            style: TextStyle(color: Colors.white, fontSize: AppSizes.sm),
                          ),
                        ),
                      ],
                    )
                  : IconButton(
                      onPressed: onEdit,
                      icon: Icon(
                        Icons.edit_outlined,
                        color: Colors.grey,
                        size: AppSizes.iconSM,
                      ),
                    ),
            ],
          ),
          AppSpacing.hSM,
          isEditing ? editChild : displayChild,
        ],
      ),
    );
  }
}
