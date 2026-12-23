import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shafy/features/auth/widgets/auth_ui.dart';
import 'package:shafy/l10n/app_localizations.dart';

import '../../utils/Colors.dart';
import '../../utils/dialog_utils.dart';

class ForgetPasswordScreen extends StatefulWidget {
  static const String route = "ForgetPasswordScreen";

  const ForgetPasswordScreen({super.key});

  @override
  State<ForgetPasswordScreen> createState() => _ForgetPasswordScreenState();
}

class _ForgetPasswordScreenState extends State<ForgetPasswordScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'ForgetPasswordScreen',
      screenClass: 'ForgetPasswordScreen',
    );
  }

  AppLocalizations get l10n => AppLocalizations.of(context)!;
  final emailController = TextEditingController();
  bool _isLoading = false;
  bool _emailSent = false;

  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    emailController.dispose();
    super.dispose();
  }

  void _startCooldownTimer() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = 60);

    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_cooldownSeconds > 1) {
        if (mounted) {
          setState(() => _cooldownSeconds--);
        }
      } else {
        timer.cancel();
        if (mounted) {
          setState(() => _cooldownSeconds = 0);
        }
      }
    });
  }

  Future<void> _resetPassword() async {
    final email = emailController.text.trim();

    if (email.isEmpty) {
      DialogUtils.showMessage(
        context: context,
        message: l10n.pleaseenteryouremailaddress,
        title: l10n.alert,
        posActionName: l10n.ok,
      );
      return;
    }

    if (_cooldownSeconds > 0) {
      DialogUtils.showMessage(
        context: context,
        message: "من فضلك انتظر $_cooldownSeconds ثانية قبل طلب رابط جديد",
        title: l10n.alert,
        posActionName: l10n.ok,
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email,
      );

      _startCooldownTimer();

      if (mounted) setState(() => _emailSent = true);
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'invalid-email':
          message = l10n.invalidEmail;
          break;
        case 'user-not-found':
          message = l10n.emailNotFound;
          break;
        case 'too-many-requests':
          message = l10n.tooMuchWaitABitAndTryAgain;
          break;
        default:
          message = "حدث خطأ: ${e.message}";
      }
      if (mounted) {
        DialogUtils.showMessage(
          context: context,
          message: message,
          title: l10n.error,
          posActionName: l10n.ok,
        );
      }
    } catch (_) {
      if (mounted) {
        DialogUtils.showMessage(
          context: context,
          message: l10n.anErrorOccurredPleaseTryAgain,
          title: l10n.error,
          posActionName: l10n.ok,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return AuthShell(
      showBackButton: true,
      appName: l10n.appName,
      title: _emailSent ? l10n.resetLinkSent : l10n.forgetPasswordTitle,
      subtitle: _emailSent
          ? (isAr
              ? 'تفقد بريدك الإلكتروني واتبع التعليمات بالأسفل'
              : 'Check your inbox and follow the steps below')
          : l10n.enterEmailResetMessage,
      cardChild: _emailSent ? _buildSuccessView(isAr) : _buildFormView(isAr),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            isAr ? 'تذكرت كلمة المرور؟ ' : 'Remembered your password? ',
            style: const TextStyle(
              color: Color(0xFF475569),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          InkWell(
            onTap: () => Navigator.pop(context),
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

  Widget _buildFormView(bool isAr) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: AppColors.blueColor.withValues(alpha: 0.10),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.blueColor.withValues(alpha: 0.22),
              ),
            ),
            child: const Icon(
              Icons.lock_reset_rounded,
              color: AppColors.blueColor,
              size: 34,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          isAr
              ? 'أدخل بريدك الإلكتروني المسجّل وسنرسل لك رابطاً آمناً لإعادة تعيين كلمة المرور.'
              : 'Enter your registered email address and we will send you a secure reset link.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFF64748B),
            fontSize: 13.5,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 22),
        AuthInputField(
          controller: emailController,
          label: l10n.email,
          hint: 'example@email.com',
          icon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.email],
        ),
        const SizedBox(height: 22),
        AuthPrimaryButton(
          text: _cooldownSeconds > 0
              ? (isAr
                  ? 'انتظر ($_cooldownSeconds) ثانية'
                  : 'Wait (${_cooldownSeconds}s)')
              : l10n.sendResetLink,
          icon: Icons.send_rounded,
          isLoading: _isLoading,
          enabled: _cooldownSeconds == 0,
          onPressed: _resetPassword,
        ),
      ],
    );
  }

  Widget _buildSuccessView(bool isAr) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.greenColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.greenColor.withValues(alpha: 0.30),
              ),
            ),
            child: const Icon(
              Icons.mark_email_read_rounded,
              color: AppColors.greenColor,
              size: 36,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          isAr
              ? 'تم إرسال رابط إعادة التعيين إلى:'
              : 'A password reset link was sent to:',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFF475569),
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.blueColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.blueColor.withValues(alpha: 0.22),
              ),
            ),
            child: Text(
              emailController.text.trim(),
              style: const TextStyle(
                color: AppColors.blueColor,
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Warning / Instructions Box
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.amber.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: Colors.amber.shade900,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isAr ? "تعليمات هامة جداً" : "Important Instructions",
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: Colors.amber.shade900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                isAr
                    ? "1. افتح أحدث رسالة وصلت بريدك فقط (الروابط القديمة تلغى تلقائياً).\n"
                        "2. افحص مجلد الـ Spam / Junk إذا لم تجد الرسالة في الـ Inbox.\n"
                        "3. افتح الرابط في المتصفح مباشرة للبدء في تغيير كلمة السر."
                    : "1. Open only the latest email received (older links expire automatically).\n"
                        "2. Check your Spam / Junk folder if you don't see it in Inbox.\n"
                        "3. Open the link directly in your browser to reset your password.",
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF334155),
                  height: 1.65,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        AuthPrimaryButton(
          text: _cooldownSeconds > 0
              ? (isAr
                  ? "إعادة الإرسال بعد ($_cooldownSeconds) ثانية"
                  : "Resend in (${_cooldownSeconds}s)")
              : (isAr ? "إعادة إرسال الرابط" : "Resend Link"),
          icon: Icons.refresh_rounded,
          isLoading: _isLoading,
          enabled: _cooldownSeconds == 0,
          onPressed: _resetPassword,
        ),
        const SizedBox(height: 12),

        SizedBox(
          height: 50,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: BorderSide(
                color: AppColors.blueColor.withValues(alpha: 0.45),
                width: 1.4,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: () => Navigator.pop(context),
            child: Text(
              isAr ? "رجوع لتسجيل الدخول" : "Back to Login",
              style: const TextStyle(
                color: AppColors.blueColor,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),

        TextButton(
          onPressed: () {
            setState(() {
              _emailSent = false;
              emailController.clear();
            });
          },
          child: Text(
            isAr ? "إرسال إلى إيميل مختلف" : "Send to a different email",
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
            ),
          ),
        ),
      ],
    );
  }
}
