import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:shafy/Screens/legal_screen.dart';
import 'package:shafy/l10n/app_localizations.dart';

import '../../../utils/Colors.dart';
import '../login/login_screen.dart';
import '../widgets/auth_ui.dart';
import 'BuildRegisterButton.dart';

class RegisterScreen extends StatefulWidget {
  static String route = "RegisterScreen";

  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'RegisterScreen',
      screenClass: 'RegisterScreen',
    );
  }

  final nameController = TextEditingController();
  AppLocalizations get l10n => AppLocalizations.of(context)!;
  final emailController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // الموافقة على الشروط وسياسة الخصوصية (لازم تبقى هنا جوه الـ State)
  bool _acceptedLegal = false;
  bool _showLegalError = false;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return AuthShell(
      showBackButton: true,
      appName: l10n.appName,
      title: l10n.createaccount,
      subtitle: isAr
          ? 'انضم إلى قُرب وابدأ رعايتك الصحية بسهولة'
          : 'Join qorb and start your healthcare journey',
      cardChild: AutofillGroup(
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthInputField(
                controller: nameController,
                label: l10n.fullName,
                hint: l10n.enteryourfullname,
                icon: Icons.person_outline_rounded,
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
              ),
              const SizedBox(height: 15),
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
              const SizedBox(height: 15),
              AuthInputField(
                controller: passwordController,
                label: l10n.password,
                hint: l10n.enteryourpassword,
                icon: Icons.lock_outline_rounded,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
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
              const SizedBox(height: 15),
              AuthInputField(
                controller: confirmPasswordController,
                label: l10n.confirmPassword,
                hint: isAr ? 'أعد إدخال كلمة المرور' : l10n.confirmPassword,
                icon: Icons.verified_user_outlined,
                obscureText: _obscureConfirmPassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureConfirmPassword
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: const Color(0xFF64748B),
                    size: 20,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscureConfirmPassword = !_obscureConfirmPassword;
                    });
                  },
                ),
              ),
              const SizedBox(height: 16),

              // ━━━ الموافقة على الشروط وسياسة الخصوصية ━━━
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _showLegalError && !_acceptedLegal
                      ? AppColors.redColor.withValues(alpha: 0.05)
                      : _acceptedLegal
                          ? AppColors.greenColor.withValues(alpha: 0.05)
                          : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _showLegalError && !_acceptedLegal
                        ? AppColors.redColor.withValues(alpha: 0.5)
                        : _acceptedLegal
                            ? AppColors.greenColor.withValues(alpha: 0.35)
                            : const Color(0xFFE2E8F0),
                  ),
                ),
                child: LegalConsentCheckbox(
                  value: _acceptedLegal,
                  showError: _showLegalError,
                  onChanged: (v) => setState(() {
                    _acceptedLegal = v;
                    _showLegalError = false;
                  }),
                ),
              ),
              const SizedBox(height: 20),

              // الزرار مقفول لحد ما المستخدم يوافق. الضغط عليه وهو مقفول
              // بيظهر رسالة الخطأ (من غير ما نعدّل في BuildRegisterButton).
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _acceptedLegal
                    ? null
                    : () => setState(() => _showLegalError = true),
                child: AbsorbPointer(
                  absorbing: !_acceptedLegal,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 180),
                    opacity: _acceptedLegal ? 1.0 : 0.55,
                    child: BuildRegisterButton(
                      nameController: nameController,
                      emailController: emailController,
                      passwordController: passwordController,
                      confirmPasswordController: confirmPasswordController,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            isAr ? 'لديك حساب بالفعل؟ ' : 'Already have an account? ',
            style: const TextStyle(
              color: Color(0xFF475569),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          InkWell(
            onTap: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacementNamed(context, LoginScreen.route);
              }
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                l10n.login,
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
    );
  }
}
