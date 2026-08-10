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

   ForgetPasswordScreen({super.key});

  @override
  State<ForgetPasswordScreen> createState() =>
      _ForgetPasswordScreenState();
}

class _ForgetPasswordScreenState
    extends State<ForgetPasswordScreen> {
  AppLocalizations get l10n => AppLocalizations.of(context)!;
  final emailController = TextEditingController();
  bool _isLoading = false;
  bool _emailSent = false;

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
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

    setState(() => _isLoading = true);
    try {
      // لا نتحقق من Firestore هنا: المستخدم غير مسجّل دخولاً
      // وقواعد Firestore تمنع القراءة بدون auth → permission-denied
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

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
    var height = MediaQuery.of(context).size.height;
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: AppColors.blueColor,
          iconTheme: IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Column(
            children: [

              Text(l10n.forgetPassword,
                  style: AppStyles.w800white),
            ],
          ),
          elevation: 0,
        ),
        body: SingleChildScrollView(
          padding: EdgeInsets.all(AppSizes.spaceXX),
          child: _emailSent
              ? _buildSuccessView()
              : _buildFormView(),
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
            width: 100, height: 100,
            decoration: BoxDecoration(
              color: AppColors.blueColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.lock_reset_outlined,
                color: AppColors.blueColor, size: 50),
          ),
        ),

        AppSpacing.hXXL,

        Text(l10n.forgetPasswordTitle,
            style: TextStyle(
              fontSize: AppSizes.xl2,
              fontWeight: FontWeight.bold,
            )),

        AppSpacing.hSM,

        Text(
            l10n.enterEmailResetMessage,
            style: TextStyle(
              color: Colors.grey,
              fontSize: AppSizes.md,
              height: 1.6,
            )),

        AppSpacing.hXXL,

        // Email Field
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: l10n.email,
            hintText: "example@email.com",
            prefixIcon: Icon(Icons.email_outlined),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                borderSide: BorderSide(
                    color: AppColors.blueColor, width: 2)),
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
                  borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
              elevation: 0,
            ),
            onPressed: _isLoading ? null : _resetPassword,
            child: _isLoading
                ? SizedBox(
                width: 24, height: 24,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2))
                : Text(l10n.sendResetLink,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: AppSizes.lg,
                  fontWeight: FontWeight.bold,
                )),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(height: AppSizes.h(10)),

        Container(
          width: 100, height: 100,
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.mark_email_read_outlined,
              color: Colors.green, size: 50),
        ),

        AppSpacing.hXXL,

        Text(l10n.resetLinkSent,
            style: TextStyle(
              fontSize: AppSizes.xl2,
              fontWeight: FontWeight.bold,
            )),

        AppSpacing.hMD,

        Text(
          "تفقد إيميلك:\n${emailController.text.trim()}\n\n"
              "لو مش لاقيه في الـ Inbox،\n"
              "دور في مجلد الـ Spam",
          style: TextStyle(
            color: Colors.grey,
            fontSize: AppSizes.md,
            height: 1.8,
          ),
          textAlign: TextAlign.center,
        ),

        AppSpacing.hXXL,

        SizedBox(
          width: double.infinity,
          height: AppSizes.btnLG,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.blueColor,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
              elevation: 0,
            ),
            onPressed: () => Navigator.pop(context),
            child: Text("رجوع لتسجيل الدخول",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: AppSizes.lg,
                  fontWeight: FontWeight.bold,
                )),
          ),
        ),

        AppSpacing.hLG,

        TextButton(
          onPressed: () {
            setState(() {
              _emailSent = false;
              emailController.clear();
            });
          },
          child: Text("إرسال تاني لإيميل مختلف",
              style: TextStyle(color: AppColors.blueColor)),
        ),
      ],
    );
  }
}
