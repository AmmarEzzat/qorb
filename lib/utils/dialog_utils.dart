import 'package:flutter/material.dart';

class DialogUtils {
  static bool _isLoadingShowing = false;

  static void showLoading({
    required BuildContext context,
    String message = "جاري التحميل...",
  }) {
    if (_isLoadingShowing) return;
    _isLoadingShowing = true;
    debugPrint(">>> DIALOG: Showing Loading");

    showDialog(
      barrierDismissible: false,
      context: context,
      useRootNavigator: true,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 16),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      ),
    ).then((_) {
      _isLoadingShowing = false;
      debugPrint(">>> DIALOG: Loading Hidden (via pop)");
    });
  }

  static void hideLoading(BuildContext context) {
    debugPrint(">>> DIALOG: Request Hide Loading (current: $_isLoadingShowing)");
    if (!_isLoadingShowing) return;
    try {
      _isLoadingShowing = false; // نغير الحالة فوراً لمنع التداخل
      Navigator.of(context, rootNavigator: true).pop();
    } catch (e) {
      debugPrint("Error hiding loading: $e");
    }
  }

  static void resetLoading() {
    _isLoadingShowing = false;
  }

  static void showMessage({
    required BuildContext context,
    required String message,
    String? title,
    String? posActionName,
    Function? posAction,
    String? negActionName,
    Function? negAction,
  }) {
    final actions = <Widget>[];
    if (posActionName != null) {
      actions.add(TextButton(
        onPressed: () {
          try {
            Navigator.of(context, rootNavigator: true).pop();
          } catch (_) {}
          posAction?.call();
        },
        child: Text(posActionName),
      ));
    }
    if (negActionName != null) {
      actions.add(TextButton(
        onPressed: () {
          try {
            Navigator.of(context, rootNavigator: true).pop();
          } catch (_) {}
          negAction?.call();
        },
        child: Text(negActionName),
      ));
    }

    showDialog(
      context: context,
      useRootNavigator: true,
      builder: (_) => AlertDialog(
        title: title != null ? Text(title) : null,
        content: Text(message),
        actions: actions,
      ),
    );
  }

  static void showDeleteConfirm({
    required BuildContext context,
    required String message,
    required Function onConfirm,
  }) {
    showDialog(
      context: context,
      useRootNavigator: true,
      builder: (_) => AlertDialog(
        title: Row(children: [
          Icon(Icons.warning_amber, color: Colors.red),
          SizedBox(width: 8),
          Text("تأكيد"),
        ]),
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () =>
                  Navigator.of(context, rootNavigator: true).pop(),
              child: Text("إلغاء",
                  style: TextStyle(color: Colors.grey))),
          ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red),
              onPressed: () {
                Navigator.of(context, rootNavigator: true).pop();
                onConfirm();
              },
              child: Text("تأكيد",
                  style: TextStyle(color: Colors.white))),
        ],
      ),
    );
  }

  /// دالة تنقية وترجمة استثناءات الفايربيس والشبكة لرسائل عربية مفهومة
  static String getFriendlyErrorMessage(dynamic error, {String defaultMessage = "حدث خطأ غير متوقع، يرجى المحاولة لاحقاً ⚠️"}) {
    if (error == null) return defaultMessage;
    final str = error.toString().toLowerCase();

    // 1. أخطاء الحجز المزدوج والتعارض
    if (str.contains('حجزه للتو') || str.contains('already booked') || str.contains('slot') || str.contains('booked')) {
      return "عذراً، هذا الموعد تم حجزه للتو من مريض آخر. يرجى اختيار موعد آخر. ⚠️";
    }

    // 2. أخطاء الاتصال بالشبكة والإنترنت
    if (str.contains('network') || str.contains('unavailable') || str.contains('socket') || str.contains('connection') || str.contains('offline')) {
      return "يرجى التحقق من الاتصال بالإنترنت والمحاولة مجدداً. 📶";
    }

    // 3. أخطاء تجاوز الليمت أو الكوتا (Quota / Resource Exhausted)
    if (str.contains('quota') || str.contains('resource-exhausted') || str.contains('limit')) {
      return "عذراً، خوادم النظام مشغولة حالياً. يرجى المحاولة بعد قليل. ⏳";
    }

    // 4. أخطاء الصلاحيات والوصول
    if (str.contains('permission-denied') || str.contains('unauthorized')) {
      return "عذراً، ليس لديك الصلاحية لإجراء هذه العملية. 🔒";
    }

    // 5. أخطاء تسجيل الدخول والحساب
    if (str.contains('user-not-found') || str.contains('wrong-password') || str.contains('invalid-credential') || str.contains('invalid-login-credentials')) {
      return "البريد الإلكتروني أو كلمة المرور غير صحيحة. 🔑";
    }
    if (str.contains('email-already-in-use')) {
      return "هذا البريد الإلكتروني مسجل بالفعل بحساب آخر. 📧";
    }
    if (str.contains('weak-password')) {
      return "كلمة المرور ضعيفة جداً، يرجى اختيار كلمة مرور أطول. 🔒";
    }

    // 6. أخطاء الصور والملفات
    if (str.contains('storage') || str.contains('upload') || str.contains('image')) {
      return "تعذر رفع الصورة، يرجى التحقق من الاتصال بالشبكة والمحاولة مجدداً. 🖼️";
    }

    // لو الرسالة بالعربي صريحة من قبل بدون أكواد تقنية الإنجليزي، نرجعها كما هي
    if (!str.contains('firebase') && !str.contains('exception') && !str.contains('error') && !str.contains('[')) {
      return error.toString().replaceAll('Exception: ', '').trim();
    }

    return defaultMessage;
  }

  static void showErrorDialog({
    required BuildContext context,
    required dynamic error,
    String title = "تنبيه",
  }) {
    final friendlyMsg = getFriendlyErrorMessage(error);
    showDialog(
      context: context,
      useRootNavigator: true,
      builder: (_) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 24),
            const SizedBox(width: 8),
            Text(title),
          ],
        ),
        content: Text(friendlyMsg),
        actions: [
          TextButton(
            onPressed: () {
              try {
                Navigator.of(context, rootNavigator: true).pop();
              } catch (_) {}
            },
            child: const Text("حسناً"),
          ),
        ],
      ),
    );
  }

  static void showSnackBarError({
    required BuildContext context,
    required dynamic error,
    String? customMessage,
  }) {
    final msg = customMessage ?? getFriendlyErrorMessage(error);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(msg)),
          ],
        ),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}