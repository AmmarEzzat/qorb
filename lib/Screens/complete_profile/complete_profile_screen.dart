import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shafy/core/storage/cloudinary_service.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/splash_screen/splash_screen.dart';
import 'package:shafy/widget/speialization_picker.dart';
import '../../features/view_model/auth_cubit.dart';
import '../../features/view_model/auth_state.dart';
import '../../Screens/HomeScreens/Doctor_Home/doctor_home_screen.dart';
import '../../Screens/HomeScreens/Patient_Home/patient_home_screen.dart';
import '../../Screens/assistant/assistant_home_screen.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import '../../utils/Colors.dart';
import '../../utils/app_Styles.dart';
import '../../utils/dialog_utils.dart';
import '../../widget/custom_elevated_button.dart';
import '../../widget/custom_text_field.dart';

class CompleteProfileScreen extends StatefulWidget {
  static const String route = "CompleteProfileScreen";

  CompleteProfileScreen({super.key});

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final specializationController = TextEditingController();
  final licenseController = TextEditingController();
  final phoneController = TextEditingController();
  final governorateController = TextEditingController();
  final areaController = TextEditingController();
  final clinicNameController = TextEditingController();
  String? _docUrl;
  bool _isUploadingDoc = false;

  AppLocalizations get l10n => AppLocalizations.of(context)!;
  final usernameController = TextEditingController();
  DateTime? selectedBirthDate;

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'CompleteProfileScreen',
      screenClass: 'CompleteProfileScreen',
    );
    final user = context.read<AuthCubit>().currentUser;
    if (user != null) {
      specializationController.text = user.specialization ?? '';
      licenseController.text = user.licenseNumber ?? '';
      usernameController.text = user.username ?? '';
      selectedBirthDate = user.birthDate;
    }
  }
  @override
  void dispose() {
    specializationController.dispose();
    licenseController.dispose();
    usernameController.dispose();
    phoneController.dispose();
    governorateController.dispose();
    areaController.dispose();
    clinicNameController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadSyndicateCard() async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() => _isUploadingDoc = true);
        final url = await CloudinaryService.uploadImage(image);
        setState(() {
          _docUrl = url;
          _isUploadingDoc = false;
        });
      }
    } catch (_) {
      setState(() => _isUploadingDoc = false);
    }
  }

  Future<void> pickBirthDate(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1940),
      lastDate: DateTime.now(),
    );
    if (date != null) {
      setState(() => selectedBirthDate = date);
    }
  }

  int calculateAge(DateTime birthDate) {
    final today = DateTime.now();
    int age = today.year - birthDate.year;
    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final role = (args is String && args.isNotEmpty)
        ? args
        : (context.read<AuthCubit>().currentUser?.role ?? '');
    bool isDoctor = role == "doctor";
    bool isAssistant = role == "assistant";

    if (isAssistant) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AssistantHomeScreen.route,
          (route) => false,
        );
      });
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }


    return BlocListener<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is ProfileSaved) {
            if (!context.mounted) return;
            // التوجيه لـ SplashScreen/HomeDecider ليقوم بالتقييم التلقائي وإظهار شاشة المراجعة
            Navigator.pushNamedAndRemoveUntil(
                context,
                SplashScreen.route,
                (r) => false);
          }

          if (state is AuthError) {
            DialogUtils.showMessage(
              context: context,
              message: state.message,
              title: l10n.error,
              posActionName: l10n.ok,
            );
          }
        },
      child: SafeArea(
        child: Scaffold(
          appBar: AppBar(
            backgroundColor:
            isDoctor ? AppColors.blueColor : AppColors.greenColor,
            iconTheme: IconThemeData(color: Colors.white),
            title: Column(
              children: [
                Text(l10n.completeyourdetails , style: AppStyles.semi20white),


              ],
            ),
            centerTitle: true,
          ),
          body: SingleChildScrollView(
            child: Padding(
              padding: AppSpacing.screenPadding,
              child: Column(
                children: [
                  AppSpacing.hXX,

                  // Doctor Fields
                  if (isDoctor) ...[
                    GestureDetector(
                      onTap: () {
                        SpecializationPicker.show(
                          context,
                          // ← مش محتاج تحويل لأن selectedValue nullable
                          specializationController.text.isEmpty
                              ? null
                              : specializationController.text,
                              (String val) { // ← String مش String?
                            setState(() =>
                            specializationController.text = val);
                          },
                        );
                      },
                      child: Container(
                        padding: AppSpacing.cardPadding,
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.greyColor),
                          borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.medical_services_outlined,
                                color: AppColors.greyColor, size: AppSizes.iconMD),
                            AppSpacing.wMD,
                            Expanded(
                                child: Text(
                                    specializationController.text.isEmpty
                                        ? l10n.chooseamedicalspecialty
                                        : specializationController.text,
                                    style: TextStyle(
                                      color: specializationController.text.isEmpty
                                          ? AppColors.greyColor : Colors.black,
                                      fontSize: AppSizes.md,
                                    ))),
                            Icon(Icons.arrow_drop_down,
                                color: AppColors.greyColor, size: AppSizes.iconMD),
                          ],
                        ),
                      ),
                    ),
                    AppSpacing.hMD,
                    CustomTextField(
                      borderColor: AppColors.greyColor,
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      hintText: "01xxxxxxxxx",
                      labelText: "رقم الموبايل للتواصل (إجباري) 📞",
                      prefixIcon: const Icon(Icons.phone_outlined,
                          color: AppColors.greyColor),
                      labelStyle: const TextStyle(color: AppColors.greyColor),
                    ),
                    AppSpacing.hMD,
                    CustomTextField(
                      borderColor: AppColors.greyColor,
                      controller: licenseController,
                      hintText: "e.g. 123456",
                      labelText: l10n.licenseNumber,
                      prefixIcon: const Icon(Icons.badge_outlined,
                          color: AppColors.greyColor),
                      labelStyle: const TextStyle(color: AppColors.greyColor),
                    ),
                    AppSpacing.hMD,
                    CustomTextField(
                      borderColor: AppColors.greyColor,
                      controller: clinicNameController,
                      hintText: "اسم عيادتك الفردية إن وجدت",
                      labelText: "اسم العيادة",
                      prefixIcon: const Icon(Icons.store_outlined,
                          color: AppColors.greyColor),
                      labelStyle: const TextStyle(color: AppColors.greyColor),
                    ),
                    AppSpacing.hMD,
                    Row(
                      children: [
                        Expanded(
                          child: CustomTextField(
                            borderColor: AppColors.greyColor,
                            controller: governorateController,
                            hintText: "القاهرة / الجيزة ...",
                            labelText: "المحافظة",
                            prefixIcon: const Icon(Icons.location_city,
                                color: AppColors.greyColor),
                            labelStyle: const TextStyle(color: AppColors.greyColor),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: CustomTextField(
                            borderColor: AppColors.greyColor,
                            controller: areaController,
                            hintText: "المنطقة / الحي",
                            labelText: "المنطقة",
                            prefixIcon: const Icon(Icons.map_outlined,
                                color: AppColors.greyColor),
                            labelStyle: const TextStyle(color: AppColors.greyColor),
                          ),
                        ),
                      ],
                    ),
                    AppSpacing.hMD,
                    // Upload Syndicate Card Button
                    GestureDetector(
                      onTap: _pickAndUploadSyndicateCard,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _docUrl != null ? Colors.teal.shade50 : Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _docUrl != null ? Colors.teal : AppColors.blueColor),
                        ),
                        child: Row(
                          children: [
                            Icon(_docUrl != null ? Icons.check_circle : Icons.upload_file,
                                color: _docUrl != null ? Colors.teal : AppColors.blueColor),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _docUrl != null
                                        ? "تم رفع صورة كارنيه مزاولة المهنة ✅"
                                        : "رفع صورة كارنيه النقابة / ترخيص المزاولة (إجباري) 📄",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: _docUrl != null ? Colors.teal.shade900 : AppColors.blueColor,
                                      fontSize: 13,
                                    ),
                                  ),
                                  if (_isUploadingDoc)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 4),
                                      child: Text("جاري رفع الصورة ...",
                                          style: TextStyle(fontSize: 11, color: Colors.blue)),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    AppSpacing.hMD,
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.amber.shade200),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline,
                              color: Colors.amber.shade800, size: 20),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'بعد موافقة الإدارة هتضيف سعر الكشف ومواعيد عملك '
                              'من قسم «عياداتي». تقدر تضيف أكتر من عيادة.',
                              style: TextStyle(fontSize: 12.5, height: 1.45),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Patient Fields
                  if (!isDoctor) ...[
                    CustomTextField(
                      borderColor: AppColors.greyColor,
                      controller: usernameController,
                      hintText: l10n.username,
                      labelText: l10n.username,
                      prefixIcon: const Icon(Icons.alternate_email,
                          color: AppColors.greyColor),
                      labelStyle: const TextStyle(color: AppColors.greyColor),
                    ),
                    AppSpacing.hMD,
                    GestureDetector(
                      onTap: () => pickBirthDate(context),
                      child: Container(
                        padding: AppSpacing.cardPadding,
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.greyColor),
                          borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.cake_outlined,
                                color: AppColors.greyColor, size: AppSizes.iconMD),
                            AppSpacing.wMD,
                            Text(
                              selectedBirthDate == null
                                  ? l10n.dateofBirth
                                  : "${selectedBirthDate!.day}/${selectedBirthDate!.month}/${selectedBirthDate!.year} - Age: ${calculateAge(selectedBirthDate!)}",
                              style: TextStyle(color: AppColors.greyColor, fontSize: AppSizes.md),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  AppSpacing.hXX,

                  CustomElevatedButton(
                     colorborder:  AppColors.whiteColor,
                    text: "Continue / متابعة",
                    backgroundColor:
                    isDoctor ? AppColors.blueColor : AppColors.greenColor,
                    onbuttonClicked: () async {
                      if (isDoctor) {
                        final phoneText = phoneController.text.trim();
                        final egPhoneRegExp = RegExp(r'^01[0125][0-9]{8}$');

                        if (phoneText.isEmpty || !egPhoneRegExp.hasMatch(phoneText)) {
                          DialogUtils.showMessage(
                            context: context,
                            message: "من فضلك ادخل رقم هاتف مصري صحيح يتكون من 11 رقم (مثال: 01012345678) 📞",
                            title: "تنبيه",
                            posActionName: "حسناً",
                          );
                          return;
                        }

                        if (specializationController.text.trim().isEmpty ||
                            licenseController.text.trim().isEmpty ||
                            _docUrl == null) {
                          DialogUtils.showMessage(
                            context: context,
                            message: "من فضلك ادخل التخصص، ورقم المزاولة وارفع صورة كارنيه النقابة لإكمال طلب الانضمام. 📝",
                            title: "تنبيه",
                            posActionName: "حسناً",
                          );
                          return;
                        }

                        DialogUtils.showLoading(
                          context: context,
                          message: l10n.datasavinginprogress,
                        );

                        try {
                          await context.read<AuthCubit>().saveProfile(
                            role: role,
                            specialization: specializationController.text.trim(),
                            licenseNumber: licenseController.text.trim(),
                            phone: phoneController.text.trim(),
                            governorate: governorateController.text.trim(),
                            area: areaController.text.trim(),
                            clinicName: clinicNameController.text.trim(),
                            verificationDocUrl: _docUrl,
                          );
                        } finally {
                          if (context.mounted) {
                            DialogUtils.hideLoading(context);
                          }
                        }
                      } else {
                        if (usernameController.text.isEmpty ||
                            selectedBirthDate == null) {
                          DialogUtils.showMessage(
                            context: context,
                            message: l10n.pleaseenterallthedata,
                            title: l10n.error,
                            posActionName: l10n.ok,
                          );
                          return;
                        }

                        DialogUtils.showLoading(
                          context: context,
                          message: l10n.datasavinginprogress,
                        );

                        try {
                          await context.read<AuthCubit>().saveProfile(
                            role: role,
                            username: usernameController.text,
                            birthDate: selectedBirthDate,
                          );
                        } finally {
                          if (context.mounted) {
                            DialogUtils.hideLoading(context);
                          }
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}