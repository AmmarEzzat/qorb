import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/Selected_Role/selected_role_screen.dart';
import 'package:shafy/Screens/legal_screen.dart';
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

    return BlocListener<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthSuccess) {
          if (context.mounted) {
            Navigator.pushNamed(
              context,
              SelectedRoleScreen.route,
            );
          }
        }
        if (state is AuthError) {
          DialogUtils.showErrorDialog(
            context: context,
            error: state.message,
            title: l10n.alert,
          );
        }
      },
      child: CustomElevatedButton(
        text: l10n.register,
        backgroundColor: AppColors.blueColor,
        stylebutton: const TextStyle(
          fontSize: 20,
          color: AppColors.whiteColor,
        ),
        onbuttonClicked: () async {
          if (nameController.text.trim().isEmpty ||
              emailController.text.trim().isEmpty ||
              passwordController.text.trim().isEmpty) {
            DialogUtils.showErrorDialog(
              context: context,
              error: "من فضلك قم بملء جميع البيانات المطلوبة لإنشاء الحساب. 📝",
              title: l10n.alert,
            );
            return;
          }
          if (passwordController.text !=
              confirmPasswordController.text) {
            DialogUtils.showErrorDialog(
              context: context,
              error: "كلمتا المرور غير متطابقتين، يرجى التأكد منهما. 🔒",
              title: l10n.alert,
            );
            return;
          }

          DialogUtils.showLoading(
            context: context,
            message: l10n.accountcreationisunderway,
          );

          final cubit = context.read<AuthCubit>();

          try {
            await cubit.register(
              emailController.text.trim(),
              passwordController.text.trim(),
              nameController.text.trim(),
            );

            // الحساب اتعمل: سجّل موافقة المستخدم على الشروط (وقت + رقم النسخة).
            // الزرار نفسه مقفول من RegisterScreen لحد ما يوافق، فوصولنا هنا
            // معناه إنه وافق. من غير await عشان ما نأخرش إخفاء الـ loading،
            // والدالة بتتجاهل أي فشل بصمت.
            if (cubit.state is AuthSuccess) {
              LegalConsent.record();
            }
          } finally {
            if (context.mounted) {
              DialogUtils.hideLoading(context);
            }
          }
        },
      ),
    );
  }
}