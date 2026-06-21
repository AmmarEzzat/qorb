import 'package:flutter/material.dart';

class DialogUtils {
  static bool _isLoadingShowing = false;

  static void showLoading({
    required BuildContext context,
    required String message,
  }) {
    if (_isLoadingShowing) return;
    _isLoadingShowing = true;
    showDialog(
      barrierDismissible: false,
      context: context,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(message),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void hideLoading(BuildContext context) {
    if (!_isLoadingShowing) return;
    _isLoadingShowing = false;
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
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
    List<Widget> actions = [];
    if (posActionName != null) {
      actions.add(TextButton(
        onPressed: () {
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          }
          posAction?.call();
        },
        child: Text(posActionName),
      ));
    }
    if (negActionName != null) {
      actions.add(TextButton(
        onPressed: () {
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          }
          negAction?.call();
        },
        child: Text(negActionName),
      ));
    }
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(message),
        title: title != null ? Text(title) : null,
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
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning_amber, color: Colors.red),
            SizedBox(width: 8),
            Text("تأكيد الحذف"),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("إلغاء",
                style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              onConfirm();
            },
            child: Text("حذف",
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}