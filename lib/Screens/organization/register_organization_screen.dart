// lib/Screens/organization/register_organization_screen.dart
//
// تتفتح بعد ما مدير المؤسسة يعمل حساب عادي (email/password) ويختار
// role = 'organization_admin' من شاشة اختيار الدور — بنفس منطق
// CompleteProfileScreen الموجودة، دي فعليًا "استكمال بروفايل" لكن
// لدور المؤسسة بدل دكتور/مريض.

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/organization/organization_home_screen.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/organization/view_model/organization_state.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/dialog_utils.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shafy/core/storage/cloudinary_service.dart';
import 'package:shafy/widget/custom_text_field.dart';
import 'package:shafy/widget/custom_elevated_button.dart';

class RegisterOrganizationScreen extends StatefulWidget {
  static const String route = "RegisterOrganizationScreen";
  const RegisterOrganizationScreen({super.key});

  @override
  State<RegisterOrganizationScreen> createState() =>
      _RegisterOrganizationScreenState();
}

class _RegisterOrganizationScreenState
    extends State<RegisterOrganizationScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'RegisterOrganizationScreen',
      screenClass: 'RegisterOrganizationScreen',
    );
  }

  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final responsiblePersonController = TextEditingController();
  final doctorsCountController = TextEditingController();
  final orgTypeController = TextEditingController();
  final List<String> _docUrls = [];
  bool _isUploadingDoc = false;
  bool _isNavigating = false;

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    responsiblePersonController.dispose();
    doctorsCountController.dispose();
    orgTypeController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadMultipleDocs() async {
    try {
      final picker = ImagePicker();
      final List<XFile> images = await picker.pickMultiImage();
      if (images.isNotEmpty) {
        setState(() => _isUploadingDoc = true);
        for (var image in images) {
          final url = await CloudinaryService.uploadImage(image);
          if (url != null && url.isNotEmpty) {
            _docUrls.add(url);
          }
        }
        setState(() => _isUploadingDoc = false);
      }
    } catch (_) {
      setState(() => _isUploadingDoc = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<OrganizationCubit, OrganizationState>(
      listenWhen: (previous, current) {
        // لو بدأنا عملية الانتقال بالفعل، نرفض أي تحديثات تانية من الـ Cubit
        // عشان لودينج الهوم سكرين ميفعلش لودينج هنا بالخطأ.
        if (_isNavigating) return false;
        return true;
      },
      listener: (context, state) {
        debugPrint("========== ORGANIZATION STATE ==========");
        debugPrint("STATE: ${state.runtimeType}");

        if (state is OrganizationLoading) {
          DialogUtils.showLoading(
            context: context,
            message: "جاري الإنشاء...",
          );
          return;
        }

        if (state is OrganizationLoaded) {
          _isNavigating = true; // نمنع أي لودينج تاني يظهر من الشاشة دي
          DialogUtils.hideLoading(context);

          // توجيه لـ SplashScreen/HomeDecider ليقوم بالتقييم التلقائي لحالة الاعتماد والاشتراك
          Navigator.pushNamedAndRemoveUntil(
            context,
            "SplashScreen",
            (r) => false,
          );
          return;
        }

        if (state is OrganizationError) {
          DialogUtils.hideLoading(context);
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
          appBar: AppBar(
            backgroundColor: AppColors.blueColor,
            iconTheme: const IconThemeData(color: Colors.white),
            centerTitle: true,
            title: Text("بيانات المؤسسة", style: AppStyles.semi20white),
          ),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSpacing.hXX,
                Text(
                  "بيانات التواصل والاعتماد للمؤسسة 🏥",
                  style: AppStyles.semi16black,
                ),
                AppSpacing.hMD,
                CustomTextField(
                  borderColor: AppColors.greyColor,
                  controller: nameController,
                  keyboardType: TextInputType.name,
                  hintText: "مثال: مستشفى العربي",
                  labelText: "اسم المؤسسة (إجباري)",
                  prefixIcon: const Icon(Icons.local_hospital_outlined,
                      color: AppColors.greyColor),
                  labelStyle: const TextStyle(color: AppColors.greyColor),
                ),
                AppSpacing.hMD,
                CustomTextField(
                  borderColor: AppColors.greyColor,
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  hintText: "01xxxxxxxxx",
                  labelText: "رقم الموبايل للتواصل والمسؤول (إجباري) 📞",
                  prefixIcon: const Icon(Icons.phone_outlined,
                      color: AppColors.greyColor),
                  labelStyle: const TextStyle(color: AppColors.greyColor),
                ),
                AppSpacing.hMD,
                CustomTextField(
                  borderColor: AppColors.greyColor,
                  controller: responsiblePersonController,
                  keyboardType: TextInputType.name,
                  hintText: "اسم المدير أو الشخص المسؤول",
                  labelText: "اسم الشخص المسؤول",
                  prefixIcon: const Icon(Icons.person_outline,
                      color: AppColors.greyColor),
                  labelStyle: const TextStyle(color: AppColors.greyColor),
                ),
                AppSpacing.hMD,
                CustomTextField(
                  borderColor: AppColors.greyColor,
                  controller: doctorsCountController,
                  keyboardType: TextInputType.number,
                  hintText: "مثال: 5",
                  labelText: "عدد الأطباء بالمؤسسة (إجباري) 👨‍⚕️",
                  prefixIcon: const Icon(Icons.groups_outlined,
                      color: AppColors.greyColor),
                  labelStyle: const TextStyle(color: AppColors.greyColor),
                ),
                AppSpacing.hMD,
                CustomTextField(
                  borderColor: AppColors.greyColor,
                  controller: orgTypeController,
                  keyboardType: TextInputType.text,
                  hintText: "مستشفى / مجمع عيادات / مركز طبي ...",
                  labelText: "نوع المؤسسة",
                  prefixIcon: const Icon(Icons.business_outlined,
                      color: AppColors.greyColor),
                  labelStyle: const TextStyle(color: AppColors.greyColor),
                ),
                AppSpacing.hMD,
                // Upload Document Button
                GestureDetector(
                  onTap: _pickAndUploadMultipleDocs,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _docUrls.isNotEmpty ? Colors.teal.shade50 : Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _docUrls.isNotEmpty ? Colors.teal : AppColors.blueColor),
                    ),
                    child: Row(
                      children: [
                        Icon(_docUrls.isNotEmpty ? Icons.check_circle : Icons.upload_file,
                            color: _docUrls.isNotEmpty ? Colors.teal : AppColors.blueColor),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _docUrls.isNotEmpty
                                    ? "تم رفع ${_docUrls.length} صور لكارنيهات وسجل المؤسسة ✅"
                                    : "رفع صور متعددة لكارنيهات الأطباء والسجل التجاري (إجباري) 📄",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: _docUrls.isNotEmpty ? Colors.teal.shade900 : AppColors.blueColor,
                                  fontSize: 13,
                                ),
                              ),
                              if (_isUploadingDoc)
                                const Padding(
                                  padding: EdgeInsets.only(top: 4),
                                  child: Text("جاري رفع الصور ...",
                                      style: TextStyle(fontSize: 11, color: Colors.blue)),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                AppSpacing.hXX,
                CustomElevatedButton(
                  colorborder: AppColors.whiteColor,
                  text: "متابعة إرسال الطلب",
                  backgroundColor: AppColors.blueColor,
                  onbuttonClicked: () {
                    final doctorsCount = int.tryParse(doctorsCountController.text.trim()) ?? 0;
                    final phoneText = phoneController.text.trim();
                    final egPhoneRegExp = RegExp(r'^01[0125][0-9]{8}$');

                    if (phoneText.isEmpty || !egPhoneRegExp.hasMatch(phoneText)) {
                      DialogUtils.showMessage(
                        context: context,
                        message: "من فضلك ادخل رقم هاتف مصري صحيح يتكون من 11 رقم للمسؤول (مثال: 01012345678) 📞",
                        title: "تنبيه",
                        posActionName: "حسناً",
                      );
                      return;
                    }

                    if (nameController.text.trim().isEmpty ||
                        doctorsCount <= 0 ||
                        _docUrls.isEmpty) {
                      DialogUtils.showMessage(
                        context: context,
                        message: "من فضلك ادخل اسم المؤسسة، عدد الأطباء وارفع صور الكارنيهات والوثائق لإكمال الطلب. 📝",
                        title: "تنبيه",
                        posActionName: "حسناً",
                      );
                      return;
                    }
                    context.read<OrganizationCubit>().createOrganization(
                          name: nameController.text.trim(),
                          orgType: orgTypeController.text.trim(),
                          phone: phoneText,
                          responsiblePerson: responsiblePersonController.text.trim(),
                          estimatedDoctorsCount: doctorsCount,
                          verificationDocUrl: _docUrls.join(','),
                        );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}