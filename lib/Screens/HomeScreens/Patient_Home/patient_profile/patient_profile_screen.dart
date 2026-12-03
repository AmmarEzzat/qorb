import 'dart:io';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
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
import 'package:shafy/widget/custom_elevated_button.dart';

import 'package:shafy/utils/locale_provider.dart';

class PatientProfileScreen extends StatefulWidget {
  static const String route = "PatientProfileScreen";
  const PatientProfileScreen({super.key});

  @override
  State<PatientProfileScreen> createState() =>
      _PatientProfileScreenState();
}

class _PatientProfileScreenState extends State<PatientProfileScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'PatientProfileScreen',
      screenClass: 'PatientProfileScreen',
    );
  }

  late AppLocalizations l10n=AppLocalizations.of(context)!;

  File? _localPhoto;
  bool _uploadingPhoto = false;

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

        // ← Upload bytes على Cloudinary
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
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthError) {
          DialogUtils.showMessage(
            context: context,
            message: state.message,
            title: l10n.error,
            posActionName: l10n.ok,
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
              backgroundColor: AppColors.greenColor,
              iconTheme: IconThemeData(color: Colors.white),
              centerTitle: true,
              title: Column(
                children: [
                  Text(l10n.profile, style: AppStyles.semi20white),
                ],
              ),
            ),
            body: SingleChildScrollView(
              child: Column(
                children: [
                  // Header
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(vertical: AppSizes.spaceXX),
                    decoration: BoxDecoration(
                      color: AppColors.greenColor,
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(AppSizes.radiusXXL),
                        bottomRight: Radius.circular(AppSizes.radiusXXL),
                      ),
                    ),
                    child: Column(
                      children: [
                        // ← الصورة قابلة للتعديل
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
                                                  Icon(Icons.person,
                                                      color: AppColors.greenColor,
                                                      size: 50))
                                          : Icon(Icons.person,
                                              color: AppColors.greenColor,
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
                                  bottom: 0, right: 0,
                                  child: Container(
                                    padding: EdgeInsets.all(AppSizes.spaceXS),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: AppColors.greenColor,
                                          width: 2),
                                    ),
                                    child: Icon(Icons.camera_alt,
                                        color: AppColors.greenColor,
                                        size: AppSizes.sm),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        SizedBox(height: AppSizes.h(2)),
                        Text(user?.name ?? '',
                            style: AppStyles.semi20white),
                        Text(user?.email ?? '',
                            style: AppStyles.w800white),
                        SizedBox(height: AppSizes.h(2)),
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceXS),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(AppSizes.radiusXL),
                          ),
                          child: Text(
                              user?.username ?? '',
                              style: TextStyle(
                                  color: Colors.white, fontSize: AppSizes.md)),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: AppSizes.h(5)),

                  Padding(
                    padding: AppSpacing.screenPadding,
                    child: Column(
                      children: [
                        _buildInfoCard(
                          icon: Icons.email_outlined,
                          label: l10n.email,
                          value: user?.email ?? '',
                        ),
                        // _buildInfoCard(
                        //   icon: Icons.phone_outlined,
                        //   label: l10n.assistantPhone,
                        //   value: user?.phone ?? '',
                        // ),
                        _buildInfoCard(
                          icon: Icons.cake_outlined,
                          label: l10n.appointmentDate,
                          value: "${user?.age ?? 0} ",
                        ),
                        _buildInfoCard(
                          icon: Icons.alternate_email,
                          label: l10n.patient,
                          value: user?.username ?? '',
                        ),
                        _buildInfoCard(
                          icon: Icons.language_outlined,
                          label: l10n.language,
                          value: context.watch<LocaleProvider>().isArabic
                              ? "العربية 🇪🇬"
                              : "English 🇬🇧",
                          onTap: () => context.read<LocaleProvider>().toggleLocale(),
                        ),

                        SizedBox(height: AppSizes.h(5)),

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
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: Text(l10n.cancel),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: Text(
                                      l10n.delete,
                                      style: const TextStyle(color: Colors.red),
                                    ),
                                  ),
                                ],
                              ),
                            );
                            if (confirm != true || !context.mounted) return;

                            await context.read<AuthCubit>().deleteOwnAccount(
                                  reason: 'حذف الحساب بطلب من المستخدم',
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

  Widget _buildInfoCard({
    required IconData icon,
    required String label,
    required String value,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: AppSpacing.cardMarginBottom,
        padding: AppSpacing.cardPadding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppSizes.radiusMD),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(AppSizes.spaceSM),
              decoration: BoxDecoration(
                color: AppColors.greenColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppSizes.radiusSM),
              ),
              child: Icon(icon, color: AppColors.greenColor, size: AppSizes.iconMD),
            ),
            AppSpacing.wMD,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(color: Colors.grey, fontSize: AppSizes.sm)),
                  Text(value,
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: AppSizes.md)),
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
}
