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
        if (state is AuthLoading) {
          DialogUtils.showLoading(
            context: context,
            message: l10n.loggingin,
          );
        }
        if (state is AuthSuccess) {
          DialogUtils.hideLoading(context);
          // الـ StreamBuilder في main.dart هيتحكم في Navigation
        }
        if (state is AuthError) {
          DialogUtils.hideLoading(context);
          DialogUtils.showMessage(
            context: context,
            message: state.message,
            title: l10n.error,
            posActionName: l10n.ok,
          );
        }
      },
      child: CustomElevatedButton(
        text: l10n.login,
        colorborder: AppColors.whiteColor,
        onbuttonClicked: () {
          if (emailController.text.isEmpty || passwordController.text.isEmpty) {
            DialogUtils.showMessage(
              context: context,
              message: l10n.fillAllFields,
              title: l10n.error,
              posActionName: l10n.error,
            );
            return;
          }
          context.read<AuthCubit>().login(
            emailController.text.trim(),
            passwordController.text.trim(),
          );
        },
      ),
    );
  }
}
