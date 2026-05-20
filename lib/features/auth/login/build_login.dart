import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_home_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_home_screen.dart';
import 'package:shafy/Screens/Selected_Role/selected_role_screen.dart';
import 'package:shafy/utils/dialog_utils.dart';
import '../../../utils/Colors.dart';
import '../../../widget/custom_elevated_button.dart';
import '../../view_model/auth_cubit.dart';
import '../../view_model/auth_state.dart';

class BuildLoginButton extends StatelessWidget {
  final TextEditingController emailController;
  final TextEditingController passwordController;

  const BuildLoginButton({
    super.key,
    required this.emailController,
    required this.passwordController,
  });

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthLoading) {
          DialogUtils.showLoading(
            context: context,
            message: "جاري تسجيل الدخول...",
          );
        }
        // في BuildLoginButton
        if (state is AuthSuccess) {
          DialogUtils.hideLoading(context);
          if (state.role == 'doctor') {
            Navigator.pushNamedAndRemoveUntil(
              context,
              DoctorHomeScreen.route,
                  (route) => false, // ← بيمسح كل الـ history
            );
          } else if (state.role == 'patient') {
            Navigator.pushNamedAndRemoveUntil(
              context,
              PatientHomeScreen.route,
                  (route) => false,
            );
          } else {
            Navigator.pushNamedAndRemoveUntil(
              context,
              SelectedRoleScreen.route,
                  (route) => false,
            );
          }
        }
        if (state is AuthError) {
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
        return CustomElevatedButton(
          text: 'Login / تسجيل الدخول',
          colorborder: AppColors.whiteColor,
          onbuttonClicked: () {
            if (emailController.text.isEmpty ||
                passwordController.text.isEmpty) {
              DialogUtils.showMessage(
                context: context,
                message: "من فضلك ادخل البيانات",
                title: "خطأ",
                posActionName: "حسناً",
              );
              return;
            }
            context.read<AuthCubit>().login(
              emailController.text,
              passwordController.text,
            );
          },
        );
      },
    );
  }
}