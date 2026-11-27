import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/auth/Register/register_screen.dart';
import 'package:shafy/features/auth/login/login_screen.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/widget/custom_elevated_button.dart';

/// Shown when the signed-in user document is soft-deleted.
/// Explains why the account was removed and offers a path to register again.
class AccountDeletedScreen extends StatelessWidget {
  static const String route = 'AccountDeletedScreen';

  final String deletionReason;
  final String? email;

  const AccountDeletedScreen({
    super.key,
    required this.deletionReason,
    this.email,
  });

  Future<void> _goRegister(BuildContext context) async {
    await context.read<AuthCubit>().logout();
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      RegisterScreen.route,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.red.shade700,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'تم حذف الحساب',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.cardPadding,
        child: Column(
          children: [
            AppSpacing.hLG,
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.person_off_outlined,
                size: 60,
                color: Colors.red.shade700,
              ),
            ),
            AppSpacing.hMD,
            Text(
              'هذا الحساب لم يعد متاحاً على المنصة',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.red.shade900,
              ),
              textAlign: TextAlign.center,
            ),
            AppSpacing.hSM,
            if (email != null && email!.isNotEmpty) ...[
              Text(
                email!,
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                textAlign: TextAlign.center,
              ),
              AppSpacing.hSM,
            ],
            Container(
              width: double.infinity,
              padding: AppSpacing.cardPadding,
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'سبب الحذف:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.red.shade900,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    deletionReason.isNotEmpty
                        ? deletionReason
                        : 'تم حذف هذا الحساب من قبل الإدارة.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.red.shade800,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            AppSpacing.hLG,
            Text(
              'يمكنك إنشاء حساب جديد بنفس البريد أو ببريد آخر بعد حذف حساب الدخول من النظام. '
              'إذا ظهر أن البريد مستخدم، تواصل مع الدعم لإكمال تحرير البريد.',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade700,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            AppSpacing.hLG,
            CustomElevatedButton(
              text: 'إنشاء حساب جديد',
              onbuttonClicked: () => _goRegister(context),
              backgroundColor: AppColors.blueColor,
            ),
            AppSpacing.hSM,
            TextButton(
              onPressed: () async {
                await context.read<AuthCubit>().logout();
                if (!context.mounted) return;
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  LoginScreen.route,
                  (route) => false,
                );
              },
              child: const Text('تسجيل الخروج'),
            ),
          ],
        ),
      ),
    );
  }
}
