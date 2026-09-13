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
}