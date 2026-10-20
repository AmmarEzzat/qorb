import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/l10n/app_localizations.dart';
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
  void dispose() {
    specializationController.dispose();
    licenseController.dispose();
    usernameController.dispose();
    super.dispose();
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
            // ← Navigation يدوي هنا لأن StreamBuilder مش بيشوف
            // تغيير الـ role في Firestore تلقائياً
            if (!context.mounted) return;
            if (state.role == 'doctor') {
              Navigator.pushNamedAndRemoveUntil(
                  context,
                  DoctorHomeScreen.route,
                      (r) => false);
            } else {
              Navigator.pushNamedAndRemoveUntil(
                  context,
                  PatientHomeScreen.route,
                      (r) => false);
            }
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
                      controller: licenseController,
                      hintText: "e.g. 123456",
                      labelText: l10n.licenseNumber,
                      prefixIcon: Icon(Icons.badge_outlined,
                          color: AppColors.greyColor),
                      labelStyle: TextStyle(color: AppColors.greyColor),
                    ),
                  ],

                  // Patient Fields
                  if (!isDoctor) ...[
                    CustomTextField(
                      borderColor: AppColors.greyColor,
                      controller: usernameController,
                      hintText: l10n.username,
                      labelText: l10n.username,
                      prefixIcon: Icon(Icons.alternate_email,
                          color: AppColors.greyColor),
                      labelStyle: TextStyle(color: AppColors.greyColor),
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
                        if (specializationController.text.isEmpty ||
                            licenseController.text.isEmpty) {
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
                            specialization: specializationController.text,
                            licenseNumber: licenseController.text,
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