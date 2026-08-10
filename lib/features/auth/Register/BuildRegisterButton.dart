import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/Selected_Role/selected_role_screen.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/dialog_utils.dart';
import '../../../utils/Colors.dart';
import '../../../widget/custom_elevated_button.dart';
import '../../view_model/auth_cubit.dart';
import '../../view_model/auth_state.dart';

class BuildRegisterButton extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;

  const BuildRegisterButton({
    super.key,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.confirmPasswordController,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is! AuthLoading) {
          DialogUtils.hideLoading(context);
        }
        if (state is AuthLoading) {
          DialogUtils.showLoading(
            context: context,
            message: l10n.accountcreationisunderway,
          );
          return;
        }
        if (state is AuthSuccess) {
          // ← روح لـ SelectedRoleScreen بس من غير pushNamedAndRemoveUntil
          // عشان StreamBuilder في main ميتعارضش
          if (context.mounted) {
            Navigator.pushNamed(
              context,
              SelectedRoleScreen.route,
            );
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
      builder: (context, state) {
        return CustomElevatedButton(
          text: l10n.register,
          backgroundColor: AppColors.blueColor,
          stylebutton: TextStyle(
            fontSize: 20,
            color: AppColors.whiteColor,
          ),
          onbuttonClicked: () {
            if (nameController.text.isEmpty ||
                emailController.text.isEmpty ||
                passwordController.text.isEmpty) {
              DialogUtils.showMessage(
                context: context,
                message: l10n.pleaseenterallthedata,
                title: l10n.error,
                posActionName: l10n.ok,
              );
              return;
            }
            if (passwordController.text !=
                confirmPasswordController.text) {
              DialogUtils.showMessage(
                context: context,
                message: l10n.passwordMismatch,
                title: l10n.error,
                posActionName: l10n.ok,
              );
              return;
            }
            context.read<AuthCubit>().register(
              emailController.text.trim(),
              passwordController.text.trim(),
              nameController.text.trim(),
            );
          },
        );
      },
    );
  }
}