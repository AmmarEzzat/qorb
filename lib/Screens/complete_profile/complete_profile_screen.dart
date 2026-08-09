import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/widget/speialization_picker.dart';
import '../../features/view_model/auth_cubit.dart';
import '../../features/view_model/auth_state.dart';
import '../../Screens/HomeScreens/Doctor_Home/doctor_home_screen.dart';
import '../../Screens/HomeScreens/Patient_Home/patient_home_screen.dart';
import '../../Screens/assistant/assistant_home_screen.dart';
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
  final usernameController = TextEditingController();
  DateTime? selectedBirthDate;

  @override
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
    final role = ModalRoute.of(context)!.settings.arguments as String;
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
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return
      BlocListener<AuthCubit, AuthState>(
        listener: (context, state) {
          // ← أغلق Loading عند أي state غير Loading
          if (state is! AuthLoading) {
            DialogUtils.hideLoading(context);
          }

          if (state is AuthLoading) {
            DialogUtils.showLoading(
              context: context,
              message: "جاري حفظ البيانات...",
            );
            return;
          }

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
              title: "خطأ",
              posActionName: "حسناً",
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
                Text("Complete Profile", style: AppStyles.semi20white),
                Text("أكمل بياناتك", style: AppStyles.w800white),
              ],
            ),
            centerTitle: true,
          ),
          body: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: width * 0.05),
              child: Column(
                children: [
                  SizedBox(height: height * 0.04),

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
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.greyColor),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.medical_services_outlined,
                                color: AppColors.greyColor),
                            SizedBox(width: 12),
                            Expanded(
                                child: Text(
                                    specializationController.text.isEmpty
                                        ? "اختر التخصص الطبي"
                                        : specializationController.text,
                                    style: TextStyle(
                                      color: specializationController.text.isEmpty
                                          ? AppColors.greyColor : Colors.black,
                                      fontSize: 14,
                                    ))),
                            Icon(Icons.arrow_drop_down,
                                color: AppColors.greyColor),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: height * 0.02),
                    CustomTextField(
                      borderColor: AppColors.greyColor,
                      controller: licenseController,
                      hintText: "e.g. 123456",
                      labelText: "License Number / رقم النقابة",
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
                      hintText: "@username",
                      labelText: "Username / اسم المستخدم",
                      prefixIcon: Icon(Icons.alternate_email,
                          color: AppColors.greyColor),
                      labelStyle: TextStyle(color: AppColors.greyColor),
                    ),
                    SizedBox(height: height * 0.02),
                    GestureDetector(
                      onTap: () => pickBirthDate(context),
                      child: Container(
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.greyColor),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.cake_outlined,
                                color: AppColors.greyColor),
                            SizedBox(width: 12),
                            Text(
                              selectedBirthDate == null
                                  ? "Date of Birth / تاريخ الميلاد"
                                  : "${selectedBirthDate!.day}/${selectedBirthDate!.month}/${selectedBirthDate!.year} - Age: ${calculateAge(selectedBirthDate!)}",
                              style: TextStyle(color: AppColors.greyColor),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  SizedBox(height: height * 0.04),

                  CustomElevatedButton(
                     colorborder:  AppColors.whiteColor,
                    text: "Continue / متابعة",
                    backgroundColor:
                    isDoctor ? AppColors.blueColor : AppColors.greenColor,
                    onbuttonClicked: () {
                      if (isDoctor) {
                        if (specializationController.text.isEmpty ||
                            licenseController.text.isEmpty) {
                          DialogUtils.showMessage(
                            context: context,
                            message: "من فضلك ادخل كل البيانات",
                            title: "خطأ",
                            posActionName: "حسناً",
                          );
                          return;
                        }
                        context.read<AuthCubit>().saveProfile(
                          role: role,
                          specialization: specializationController.text,
                          licenseNumber: licenseController.text,
                        );
                      } else {
                        if (usernameController.text.isEmpty ||
                            selectedBirthDate == null) {
                          DialogUtils.showMessage(
                            context: context,
                            message: "من فضلك ادخل كل البيانات",
                            title: "خطأ",
                            posActionName: "حسناً",
                          );
                          return;
                        }
                        context.read<AuthCubit>().saveProfile(
                          role: role,
                          username: usernameController.text,
                          birthDate: selectedBirthDate,
                        );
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