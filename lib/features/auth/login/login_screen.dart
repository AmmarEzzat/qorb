import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:shafy/Screens/legal_screen.dart';
import 'package:shafy/l10n/app_localizations.dart';

import '../../../Screens/forget_password/forget_password_screen.dart';
import '../../../utils/Colors.dart';
import '../Register/register_screen.dart';
import '../widgets/auth_ui.dart';
import 'build_login.dart';

class LoginScreen extends StatefulWidget {
  static const String route = "LoginScreen";

  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'LoginScreen',
      screenClass: 'LoginScreen',
    );
  }

  AppLocalizations get l10n => AppLocalizations.of(context)!;
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return AuthShell(
      appName: l10n.appName,
      title: l10n.welcomeback,
      subtitle: isAr
          ? 'سجّل دخولك لمتابعة صحتك ومواعيدك'
          : 'Sign in to manage your care and appointments',
      cardChild: AutofillGroup(
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthInputField(
                controller: emailController,
                label: l10n.email,
                hint: isAr
                    ? 'example@email.com'
                    : l10n.pleaseenteryouremailaddress,
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: 16),
              AuthInputField(
                controller: passwordController,
                label: l10n.password,
                hint: l10n.enteryourpassword,
                icon: Icons.lock_outline_rounded,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: const Color(0xFF64748B),
                    size: 20,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () {
                    Navigator.pushNamed(context, ForgetPasswordScreen.route);
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    l10n.forgetPassword,
                    style: const TextStyle(
                      color: AppColors.blueColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              BuildLoginButton(
                emailController: emailController,
                passwordController: passwordController,
              ),
            ],
          ),
        ),
      ),
      footer: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                isAr ? 'ليس لديك حساب؟ ' : '${l10n.dontHaveAccount} ',
                style: const TextStyle(
                  color: Color(0xFF475569),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              InkWell(
                onTap: () {
                  Navigator.pushNamed(context, RegisterScreen.route);
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Text(
                    l10n.createaccount,
                    style: const TextStyle(
                      color: AppColors.blueColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const LegalLinks(textColor: Color(0xFF64748B)),
        ],
      ),
    );
  }
}
