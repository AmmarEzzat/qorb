import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/l10n/app_localizations.dart';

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
    final l10n = AppLocalizations.of(context)!;
    return BlocListener<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthError) {
          DialogUtils.showErrorDialog(
            context: context,
            error: state.message,
            title: l10n.alert,
          );
        }
      },
      child: CustomElevatedButton(
        text: l10n.login,
        colorborder: AppColors.whiteColor,
        onbuttonClicked: () async {
          if (emailController.text.trim().isEmpty || passwordController.text.trim().isEmpty) {
            DialogUtils.showErrorDialog(
              context: context,
              error: "من فضلك ادخل البريد الإلكتروني وكلمة المرور لإتمام الدخول. 🔑",
              title: l10n.alert,
            );
            return;
          }

          DialogUtils.showLoading(
            context: context,
            message: l10n.loggingin,
          );

          try {
            await context.read<AuthCubit>().login(
              emailController.text.trim(),
              passwordController.text.trim(),
            );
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
