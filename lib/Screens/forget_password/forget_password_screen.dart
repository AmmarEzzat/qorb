import 'dart:async';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import '../../utils/Colors.dart';
import '../../utils/app_Styles.dart';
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
        actionCodeSettings: ActionCodeSettings(
          url: 'https://shafy-7ed42.firebaseapp.com',
          handleCodeInApp: true,
          androidPackageName: 'com.example.shafy',
          androidInstallApp: true,
          androidMinimumVersion: '1',
          iOSBundleId: 'com.example.shafy',
        ),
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
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: AppColors.blueColor,
          iconTheme: const IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Text(l10n.forgetPassword, style: AppStyles.w800white),
          elevation: 0,
        ),
        body: SingleChildScrollView(
          padding: EdgeInsets.all(AppSizes.spaceXX),
          child: _emailSent ? _buildSuccessView() : _buildFormView(),
        ),
      ),
    );
  }

  Widget _buildFormView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: AppSizes.h(5)),

        // Icon
        Center(
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: AppColors.blueColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.lock_reset_outlined,
              color: AppColors.blueColor,
              size: 50,
            ),
          ),
        ),

        AppSpacing.hXXL,

        Text(
          l10n.forgetPasswordTitle,
          style: TextStyle(
            fontSize: AppSizes.xl2,
            fontWeight: FontWeight.bold,
          ),
        ),

        AppSpacing.hSM,

        Text(
          l10n.enterEmailResetMessage,
          style: TextStyle(
            color: Colors.grey,
            fontSize: AppSizes.md,
            height: 1.6,
          ),
        ),

        AppSpacing.hXXL,

        // Email Field
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: l10n.email,
            hintText: "example@email.com",
            prefixIcon: const Icon(Icons.email_outlined),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSizes.radiusMD),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSizes.radiusMD),
              borderSide: BorderSide(
                color: AppColors.blueColor,
                width: 2,
              ),
            ),
          ),
        ),

        AppSpacing.hXX,

        // Button
        SizedBox(
          width: double.infinity,
          height: AppSizes.btnLG,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.blueColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusMD),
              ),
              elevation: 0,
            ),
            onPressed: (_isLoading || _cooldownSeconds > 0)
                ? null
                : _resetPassword,
            child: _isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    _cooldownSeconds > 0
                        ? "انتظر ($_cooldownSeconds) ثانية"
                        : l10n.sendResetLink,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: AppSizes.lg,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(height: AppSizes.h(5)),

        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: Colors.green.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.mark_email_read_outlined,
            color: Colors.green,
            size: 50,
          ),
        ),

        AppSpacing.hXXL,

        Text(
          l10n.resetLinkSent,
          style: TextStyle(
            fontSize: AppSizes.xl2,
            fontWeight: FontWeight.bold,
          ),
        ),

        AppSpacing.hMD,

        Text(
          "تم إرسال رابط إعادة التعيين إلى:\n${emailController.text.trim()}",
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: AppSizes.md,
          ),
          textAlign: TextAlign.center,
        ),

        AppSpacing.hLG,

        // Warning Box
        Container(
          padding: EdgeInsets.all(AppSizes.spaceMD),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(AppSizes.radiusMD),
            border: Border.all(color: Colors.amber.shade300),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.info_outline, color: Colors.amber.shade900),
                  AppSpacing.wSM,
                  Text(
                    "تعليمات هامة جداً",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.amber.shade900,
                    ),
                  ),
                ],
              ),
              AppSpacing.hSM,
              Text(
                "1. افتح أحدث رسالة وصلت بريدك فقط (الروابط القديمة تلغى تلقائياً).\n"
                "2. افحص مجلد الـ Spam / Junk إذا لم تجد الرسالة في الـ Inbox.\n"
                "3. افتح الرابط في المتصفح مباشرة للبدء في تغيير كلمة السر.",
                style: TextStyle(
                  fontSize: AppSizes.sm,
                  color: AppColors.blackColor,
                  height: 1.6,
                ),
                textAlign: TextAlign.right,
              ),
            ],
          ),
        ),

        AppSpacing.hXXL,

        // Primary Button: Resend
        SizedBox(
          width: double.infinity,
          height: AppSizes.btnLG,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.blueColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusMD),
              ),
              elevation: 0,
            ),
            onPressed: (_isLoading || _cooldownSeconds > 0)
                ? null
                : _resetPassword,
            icon: _isLoading
                ? const SizedBox.shrink()
                : const Icon(Icons.refresh, color: Colors.white),
            label: Text(
              _cooldownSeconds > 0
                  ? "إعادة الإرسال بعد ($_cooldownSeconds) ثانية"
                  : "إعادة إرسال الرابط",
              style: TextStyle(
                color: Colors.white,
                fontSize: AppSizes.lg,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),

        AppSpacing.hMD,

        // Secondary Button: Back to login
        SizedBox(
          width: double.infinity,
          height: AppSizes.btnLG,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusMD),
              ),
            ),
            onPressed: () => Navigator.pop(context),
            child: Text(
              "رجوع لتسجيل الدخول",
              style: TextStyle(
                color: AppColors.blueColor,
                fontSize: AppSizes.md,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),

        AppSpacing.hMD,

        TextButton(
          onPressed: () {
            setState(() {
              _emailSent = false;
              emailController.clear();
            });
          },
          child: Text(
            "إرسال إلى إيميل مختلف",
            style: TextStyle(color: AppColors.blueColor),
          ),
        ),
      ],
    );
  }
}
