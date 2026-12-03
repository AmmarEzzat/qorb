// lib/features/assistant/assistant_email_checker.dart
//
// فحص مسبق قبل ما الدكتور يبعت دعوة لمساعد.
//
// بيمنع:
//   • إيميل غلط الشكل، أو إيميل الدكتور نفسه.
//   • دعوة متكررة لنفس الإيميل (معلّقة، أو مساعد مرتبط بالفعل بنفس الدكتور).
//   • إيميل مستخدم كحساب دكتور أو مريض.
//
// ⚠️ حدود مهمة (بسبب الـ Security Rules الحالية):
//   • الدكتور مايقدرش يقرا حساب مساعد مرتبط بدكتور تاني، فالفحص مش هيكشفه.
//     الحماية الفعلية موجودة في الـ rules: القاعدة U4 بتسمح بقبول الدعوة بس
//     لمستخدم دوره فاضي أو 'terminated'، فمساعد مرتبط بدكتور تاني مش هيقدر
//     يقبل. الفحص هنا لتحسين التجربة، مش حماية.
//   • فحص المرضى بيشتغل بس لدكتور حسابه معتمد ومشتركه ساري (لأن الـ rules
//     بتسمح للدكتور بقراءة المرضى بالشرط ده). غير كده بيتخطّى بصمت.
//   • الرسالة عمداً مابتقولش "دكتور" ولا "مريض"، عشان مانكشفش دور أي إيميل.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

enum AssistantEmailStatus {
  ok,
  invalidEmail,
  ownEmail,
  alreadyInvited,
  alreadyLinked,
  usedByOtherAccount,
}

class AssistantEmailCheck {
  final AssistantEmailStatus status;

  /// الإيميل بعد التنظيف (trim + lowercase). استخدمه في الحفظ في الدعوة،
  /// لأن الـ rules بتقارن assistantEmail بإيميل المستخدم lowercase.
  final String email;

  /// رسالة جاهزة للعرض للمستخدم (null لو ok).
  final String? message;

  const AssistantEmailCheck(this.status, this.email, [this.message]);

  bool get ok => status == AssistantEmailStatus.ok;
  bool get blocked => !ok;
}

class AssistantEmailChecker {
  AssistantEmailChecker._();

  static final RegExp _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static Future<AssistantEmailCheck> check({
    required String rawEmail,
    required String doctorId,
    String? doctorEmail,
  }) async {
    final email = rawEmail.trim().toLowerCase();

    if (!_emailRe.hasMatch(email)) {
      return AssistantEmailCheck(
        AssistantEmailStatus.invalidEmail,
        email,
        'اكتب بريداً إلكترونياً صحيحاً',
      );
    }

    if (doctorEmail != null && doctorEmail.trim().toLowerCase() == email) {
      return AssistantEmailCheck(
        AssistantEmailStatus.ownEmail,
        email,
        'لا يمكنك دعوة بريدك الإلكتروني أنت',
      );
    }

    final db = FirebaseFirestore.instance;

    // 1) دعواتي أنا لنفس الإيميل
    try {
      final inv = await db
          .collection('invitations')
          .where('doctorId', isEqualTo: doctorId)
          .where('assistantEmail', isEqualTo: email)
          .get();

      for (final d in inv.docs) {
        final status = (d.data()['status'] ?? '').toString();
        if (status == 'pending') {
          return AssistantEmailCheck(
            AssistantEmailStatus.alreadyInvited,
            email,
            'أرسلت دعوة لهذا البريد بالفعل وهي بانتظار رد المساعد',
          );
        }
        if (status == 'accepted') {
          return AssistantEmailCheck(
            AssistantEmailStatus.alreadyLinked,
            email,
            'هذا البريد مرتبط بالفعل كمساعد لديك',
          );
        }
      }
    } catch (e) {
      debugPrint('ASSISTANT CHECK (invitations) skipped: $e');
    }

    // 2) الإيميل مستخدم كحساب دكتور أو مريض؟
    for (final role in const ['doctor', 'patient']) {
      if (await _existsWithRole(db, email, role)) {
        return AssistantEmailCheck(
          AssistantEmailStatus.usedByOtherAccount,
          email,
          'هذا البريد مسجّل بالفعل في التطبيق بحساب آخر. '
              'اطلب من المساعد استخدام بريد إلكتروني مختلف.',
        );
      }
    }

    return AssistantEmailCheck(AssistantEmailStatus.ok, email);
  }

  /// بيرجّع false لو الفحص ماينفعش (صلاحيات مثلاً)، عشان ما نمنعش دعوة سليمة.
  static Future<bool> _existsWithRole(
      FirebaseFirestore db,
      String email,
      String role,
      ) async {
    try {
      final snap = await db
          .collection('users')
          .where('email', isEqualTo: email)
          .where('role', isEqualTo: role)
          .limit(1)
          .get();
      return snap.docs.isNotEmpty;
    } catch (e) {
      debugPrint('ASSISTANT CHECK (users/$role) skipped: $e');
      return false;
    }
  }
}