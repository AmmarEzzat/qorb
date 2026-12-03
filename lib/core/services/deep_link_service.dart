import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/dialog_utils.dart';

class DeepLinkService {

  static final DeepLinkService _instance = DeepLinkService._internal();
  factory DeepLinkService() => _instance;
  DeepLinkService._internal();

  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _sub;

  /// Global key to access build context for showing dialogs anywhere in the app
  static GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  static String? _currentUidKey = 'initial_uninitialized';

  static GlobalKey<NavigatorState> get navigatorKey => _navigatorKey;

  /// Returns a fresh GlobalKey<NavigatorState> whenever user auth state changes,
  /// forcing MaterialApp to reset its Navigator route stack to the new 'home' screen.
  static GlobalKey<NavigatorState> getKeyForUser(String? uid) {
    if (_currentUidKey != uid) {
      _currentUidKey = uid;
      _navigatorKey = GlobalKey<NavigatorState>();
      DialogUtils.resetLoading();
    }
    return _navigatorKey;
  }

  /// Initialize deep link listening
  Future<void> initialize() async {
    try {
      // Handle link when app is opened from a terminated state
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        _handleUri(initialUri);
      }

      // Handle link when app is in background or foreground
      _sub = _appLinks.uriLinkStream.listen(
        (uri) {
          _handleUri(uri);
        },
        onError: (err) {
          debugPrint('DeepLinkService error: $err');
        },
      );
    } catch (e) {
      debugPrint('DeepLinkService init error: $e');
    }
  }

  void dispose() {
    _sub?.cancel();
  }

  /// Parses incoming link and triggers corresponding action
  void _handleUri(Uri uri) {
    debugPrint('Received Deep Link: $uri');

    final mode = uri.queryParameters['mode'];
    final oobCode = uri.queryParameters['oobCode'];

    if (oobCode == null || oobCode.isEmpty) return;

    // Disabled in-app reset to allow Firebase Auth standard web reset flow
    // if (mode == 'resetPassword') {
    //   _handleResetPassword(oobCode);
    // }
  }

  /// Handles resetting password using the oobCode
  Future<void> _handleResetPassword(String oobCode) async {
    final context = navigatorKey.currentContext;
    if (context == null) {
      // Retry if context is not ready yet
      await Future.delayed(const Duration(milliseconds: 500));
      return _handleResetPassword(oobCode);
    }

    try {
      // Verify code before showing input dialog
      final email = await FirebaseAuth.instance.verifyPasswordResetCode(oobCode);

      if (!context.mounted) return;
      _showResetPasswordDialog(context, oobCode, email);
    } on FirebaseAuthException catch (e) {
      debugPrint('Reset password link error: ${e.code}');
      if (!context.mounted) return;

      String msg = 'الرابط غير صالح أو انتهت صلاحيته.';
      if (e.code == 'expired-action-code') {
        msg = 'انتهت صلاحية هذا الرابط. يرجى طلب رابط جديد.';
      } else if (e.code == 'invalid-action-code') {
        msg = 'هذا الرابط غير صحيح أو تم استخدامه مسبقاً.';
      }

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('رابط غير صالح', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text(msg),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('حسناً'),
            ),
          ],
        ),
      );
    } catch (e) {
      debugPrint('Error verifying reset code: $e');
    }
  }

  /// Dialog to enter and confirm new password inside the app
  void _showResetPasswordDialog(BuildContext context, String oobCode, String email) {
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isLoading = false;
    bool obscureNew = true;
    bool obscureConfirm = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogContext, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusXL),
              ),
              title: Column(
                children: [
                  Icon(Icons.lock_reset, size: 48, color: AppColors.blueColor),
                  AppSpacing.hSM,
                  const Text(
                    'إعادة تعيين كلمة المرور',
                    style: TextStyle(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'إعادة تعيين كلمة المرور للحساب:\n$email',
                        style: const TextStyle(fontSize: 13, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                      AppSpacing.hLG,
                      TextFormField(
                        controller: newPasswordController,
                        obscureText: obscureNew,
                        decoration: InputDecoration(
                          labelText: 'كلمة المرور الجديدة',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(obscureNew ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => obscureNew = !obscureNew),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                          ),
                        ),
                        validator: (val) {
                          if (val == null || val.length < 6) {
                            return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
                          }
                          return null;
                        },
                      ),
                      AppSpacing.hMD,
                      TextFormField(
                        controller: confirmPasswordController,
                        obscureText: obscureConfirm,
                        decoration: InputDecoration(
                          labelText: 'تأكيد كلمة المرور الجديدة',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(obscureConfirm ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => obscureConfirm = !obscureConfirm),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                          ),
                        ),
                        validator: (val) {
                          if (val != newPasswordController.text) {
                            return 'كلمتا المرور غير متطابقتين';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isLoading ? null : () => Navigator.pop(dialogContext),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.blueColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                    ),
                  ),
                  onPressed: isLoading
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;


                          setState(() => isLoading = true);

                          try {
                            await FirebaseAuth.instance.confirmPasswordReset(
                              code: oobCode,
                              newPassword: newPasswordController.text.trim(),
                            );

                            if (!dialogContext.mounted) return;
                            Navigator.pop(dialogContext);

                            // Show success message
                            showDialog(
                              context: context,
                              builder: (successCtx) => AlertDialog(
                                icon: const Icon(Icons.check_circle, color: Colors.green, size: 48),
                                title: const Text('تم بنجاح'),
                                content: const Text('تمت إعادة تعيين كلمة المرور بنجاح. يمكنك الآن تسجيل الدخول بكلمة المرور الجديدة.'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(successCtx),
                                    child: const Text('حسناً'),
                                  ),
                                ],
                              ),
                            );
                          } on FirebaseAuthException catch (e) {
                            setState(() => isLoading = false);
                            String err = 'حدث خطأ أثناء تغيير كلمة المرور.';
                            if (e.code == 'weak-password') {
                              err = 'كلمة المرور ضعيفة جداً.';
                            }
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                              SnackBar(content: Text(err), backgroundColor: Colors.red),
                            );
                          } catch (e) {
                            setState(() => isLoading = false);
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                              const SnackBar(
                                content: Text('حدث خطأ غير متوقع.'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('تأكيد', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
