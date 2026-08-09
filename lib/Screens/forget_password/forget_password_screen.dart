import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../utils/Colors.dart';
import '../../utils/app_Styles.dart';
import '../../utils/dialog_utils.dart';

class ForgetPasswordScreen extends StatefulWidget {
  static const String route = "ForgetPasswordScreen";
  const ForgetPasswordScreen({super.key});

  @override
  State<ForgetPasswordScreen> createState() =>
      _ForgetPasswordScreenState();
}

class _ForgetPasswordScreenState
    extends State<ForgetPasswordScreen> {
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
        message: "من فضلك ادخل الإيميل",
        title: "تنبيه",
        posActionName: "حسناً",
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
          message = "الإيميل غير صحيح";
          break;
        case 'user-not-found':
          message = "الإيميل ده مش مسجل في شافي";
          break;
        case 'too-many-requests':
          message = "كتير أوي، استنى شوية وحاول تاني";
          break;
        default:
          message = "حدث خطأ: ${e.message}";
      }
      if (mounted) {
        DialogUtils.showMessage(
          context: context,
          message: message,
          title: "خطأ",
          posActionName: "حسناً",
        );
      }
    } catch (_) {
      if (mounted) {
        DialogUtils.showMessage(
          context: context,
          message: "حدث خطأ، حاول مرة أخرى",
          title: "خطأ",
          posActionName: "حسناً",
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: AppColors.blueColor,
          iconTheme: IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Column(
            children: [
              Text("Forget Password",
                  style: AppStyles.semi20white),
              Text("نسيت كلمة المرور",
                  style: AppStyles.w800white),
            ],
          ),
          elevation: 0,
        ),
        body: SingleChildScrollView(
          padding: EdgeInsets.all(24),
          child: _emailSent
              ? _buildSuccessView(height)
              : _buildFormView(height),
        ),
      ),
    );
  }

  Widget _buildFormView(double height) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: height * 0.05),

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

        SizedBox(height: 32),

        Text("إعادة تعيين كلمة المرور",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            )),

        SizedBox(height: 8),

        Text(
            "ادخل إيميلك وهنبعتلك رابط\n"
                "لإعادة تعيين كلمة المرور",
            style: TextStyle(
              color: Colors.grey,
              fontSize: 14,
              height: 1.6,
            )),

        SizedBox(height: 32),

        // Email Field
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: "الإيميل",
            hintText: "example@email.com",
            prefixIcon: Icon(Icons.email_outlined),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                    color: AppColors.blueColor, width: 2)),
          ),
        ),

        SizedBox(height: 24),

        // Button
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.blueColor,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            onPressed: _isLoading ? null : _resetPassword,
            child: _isLoading
                ? SizedBox(
                width: 24, height: 24,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2))
                : Text("إرسال رابط التغيير",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                )),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessView(double height) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(height: height * 0.1),

        Container(
          width: 100, height: 100,
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.mark_email_read_outlined,
              color: Colors.green, size: 50),
        ),

        SizedBox(height: 32),

        Text("تم إرسال الرابط! ✅",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            )),

        SizedBox(height: 12),

        Text(
          "تفقد إيميلك:\n${emailController.text.trim()}\n\n"
              "لو مش لاقيه في الـ Inbox،\n"
              "دور في مجلد الـ Spam",
          style: TextStyle(
            color: Colors.grey,
            fontSize: 14,
            height: 1.8,
          ),
          textAlign: TextAlign.center,
        ),

        SizedBox(height: 32),

        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.blueColor,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            onPressed: () => Navigator.pop(context),
            child: Text("رجوع لتسجيل الدخول",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                )),
          ),
        ),

        SizedBox(height: 16),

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
