// lib/features/assistant/view_model/assistant_cubit.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/assistant/model/assistnt_model.dart';


abstract class AssistantState {}
class AssistantInitial extends AssistantState {}
class AssistantLoading extends AssistantState {}
class AssistantSuccess extends AssistantState {
  final List<Map<String, dynamic>> assistants;
  AssistantSuccess(this.assistants);
}
class AssistantAdded extends AssistantState {}
class AssistantError extends AssistantState {
  final String message;
  AssistantError(this.message);
}

// Queue States
class QueueLoaded extends AssistantState {
  final List<QueueModel> queue;
  QueueLoaded(this.queue);
}

class AssistantCubit extends Cubit<AssistantState> {
  AssistantCubit() : super(AssistantInitial());

  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  Future<bool> _canManageWaitingList() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return false;

    final doc = await _db.collection('users').doc(uid).get();
    final role = doc.data()?['role'];

    // الدكتور يقدر يدير قائمته دائماً
    if (role == 'doctor') return true;

    final permsRaw = doc.data()?['permissions'];
    if (permsRaw is Map<String, dynamic>) {
      return permsRaw['manageWaitingList'] == true;
    }
    return false;
  }

  // الدكتور يضيف أسيستنت
  Future<void> addAssistant({
    required String name,
    required String email,
    required String phone,
    required AssistantPermissions permissions,
  }) async {
    emit(AssistantLoading());
    try {
      final doctorUid = _auth.currentUser!.uid;
      final doctorDoc = await _db
          .collection('users').doc(doctorUid).get();
      final doctorName = doctorDoc.data()?['name'] ?? '';

      // حفظ الـ invitation
      await _db.collection('invitations').add({
        'doctorId': doctorUid,
        'doctorName': doctorName,
        'assistantName': name,
        'assistantEmail': email,
        'assistantPhone': phone,
        'permissions': permissions.toJson(),
        'status': 'pending',
        'createdAt': Timestamp.now(),
      });

      emit(AssistantAdded());
      await getAssistants();
    } catch (e) {
      emit(AssistantError(e.toString()));
    }
  }

  // جيب أسيستنتس الدكتور
  Future<void> getAssistants() async {
    emit(AssistantLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final result = await _db
          .collection('invitations')
          .where('doctorId', isEqualTo: uid)
          .get();

      final assistants = result.docs
          .where((d) =>
      d.data()['status'] != 'terminated') // ← شيل المحذوفين
          .map((d) {
        final data = Map<String, dynamic>.from(d.data());
        data['id'] = d.id;
        return data;
      }).toList();

      emit(AssistantSuccess(assistants));
    } catch (e) {
      emit(AssistantError(e.toString()));
    }
  }

  // حذف أسيستنت
  Future<void> removeAssistant(String invitationId) async {
    try {
      final invDoc = await _db
          .collection('invitations')
          .doc(invitationId)
          .get();

      final assistantUid = invDoc.data()?['assistantUid'];

      // ← امسح الـ role من الـ user فوراً
      if (assistantUid != null) {
        await _db.collection('users')
            .doc(assistantUid)
            .update({
          'role': 'terminated', // ← مش '' عشان يعرف يظهرله شاشة
          'linkedDoctorId': FieldValue.delete(),
          'linkedDoctorName': FieldValue.delete(),
          'permissions': FieldValue.delete(),
        });
      }

      // ← غير الـ status بس مش تمسح
      await _db.collection('invitations')
          .doc(invitationId)
          .update({'status': 'terminated'});

      await getAssistants();
    } catch (e) {
      emit(AssistantError(e.toString()));
    }
  }

// ← تحديث صلاحيات الأسيستنت بعد التسجيل
  Future<void> updateAssistantPermissions({
    required String invitationId,
    required AssistantPermissions permissions,
  }) async {
    emit(AssistantLoading());
    try {
      // ← حدث الـ invitation
      await _db.collection('invitations')
          .doc(invitationId)
          .update({'permissions': permissions.toJson()});

      // ← جيب الـ assistantUid
      final invDoc = await _db
          .collection('invitations')
          .doc(invitationId)
          .get();
      final assistantUid = invDoc.data()?['assistantUid'];

      // ← حدث الـ user document فوراً
      // StreamBuilder في AssistantHomeScreen هيحس بالتغيير
      if (assistantUid != null) {
        await _db.collection('users')
            .doc(assistantUid)
            .update({'permissions': permissions.toJson()});
      }

      emit(AssistantAdded());
      await getAssistants();
    } catch (e) {
      emit(AssistantError(e.toString()));
    }
  }
  // الأسيستنت يقبل الدعوة بعد التسجيل
  Future<void> acceptInvitation({
    required String invitationId,
    required String assistantUid,
  }) async {
    emit(AssistantLoading());
    try {
      final invDoc = await _db
          .collection('invitations')
          .doc(invitationId)
          .get();

      if (!invDoc.exists) {
        emit(AssistantError('الدعوة غير موجودة'));
        return;
      }

      final data = invDoc.data()!;

      // ← بيرجع role لـ 'assistant' حتى لو كان 'terminated'
      await _db.collection('users').doc(assistantUid).update({
        'role': 'assistant', // ← مهم
        'linkedDoctorId': data['doctorId'],
        'linkedDoctorName': data['doctorName'],
        'permissions': data['permissions'],
        'invitationId': invitationId,
      });

      // ← تحديث الـ invitation
      await _db.collection('invitations')
          .doc(invitationId)
          .update({
        'status': 'accepted',
        'assistantUid': assistantUid,
      });

      emit(AssistantAdded());
    } catch (e) {
      emit(AssistantError(e.toString()));
    }
  }

  // ━━━━━━━━━━━━━━━━━━━━━
  // Queue Management
  // ━━━━━━━━━━━━━━━━━━━━━

  String get _today {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString()
        .padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> syncTodayAppointmentsToQueue(String doctorId) async {
    if (doctorId.isEmpty) return;
    if (!await _canManageWaitingList()) return;
    await _syncTodayAppointmentsToQueue(doctorId);
  }

  // جيب قائمة الانتظار اليوم
  void getTodayQueue(String doctorId) async {
    if (!await _canManageWaitingList()) {
      emit(AssistantError('لا توجد صلاحيات لإدارة قائمة الانتظار'));
      return;
    }
    emit(AssistantLoading());
    try {
      await _syncTodayAppointmentsToQueue(doctorId);

      final result = await _db
          .collection('queue')
          .where('doctorId', isEqualTo: doctorId)
          .where('date', isEqualTo: _today)
          .get();

      final queue = result.docs
          .map((d) => QueueModel.fromJson(d.data(), d.id))
          .toList();

      // ترتيب حسب الرقم
      queue.sort((a, b) =>
          a.orderNumber.compareTo(b.orderNumber));

      emit(QueueLoaded(queue));
    } catch (e) {
      emit(AssistantError(e.toString()));
    }
  }

  Future<void> _syncTodayAppointmentsToQueue(String doctorId) async {
    final aptSnap = await _db
        .collection('appointments')
        .where('doctorId', isEqualTo: doctorId)
        .where('date', isEqualTo: _today)
        .get();

    final queueSnap = await _db
        .collection('queue')
        .where('doctorId', isEqualTo: doctorId)
        .where('date', isEqualTo: _today)
        .get();

    final existingAppointmentIds = queueSnap.docs
        .map((d) => d.data()['appointmentId'])
        .whereType<String>()
        .toSet();

    // جيب أعلى رقم دور موجود حالياً
    int maxNumber = 0;
    for (final d in queueSnap.docs) {
      final num = d.data()['orderNumber'] as int? ?? 0;
      if (num > maxNumber) maxNumber = num;
    }
    var nextNumber = maxNumber + 1;

    for (final aptDoc in aptSnap.docs) {
      final data = aptDoc.data();
      final status = data['status'] ?? '';
      if (!['pending', 'confirmed'].contains(status)) continue;
      if (existingAppointmentIds.contains(aptDoc.id)) continue;

      await _db.collection('queue').add({
        'doctorId': doctorId,
        'date': _today,
        'patientName': data['patientName'] ?? '',
        'patientPhone': data['patientPhone'] ?? '',
        'appointmentId': aptDoc.id,
        'status': 'waiting',
        'orderNumber': nextNumber++,
        'isManual': false,
        'time': data['time'] ?? '',
        'createdAt': Timestamp.now(),
      });
    }
  }

  // إضافة مريض للقائمة يدوياً
  Future<void> addToQueue({
    required String doctorId,
    required String patientName,
    required String patientPhone,
    String? appointmentId,
  }) async {
    try {
      if (!await _canManageWaitingList()) {
        emit(AssistantError('لا توجد صلاحيات لإدارة قائمة الانتظار'));
        return;
      }
      // جيب آخر رقم في القائمة (الأعلى)
      final existing = await _db
          .collection('queue')
          .where('doctorId', isEqualTo: doctorId)
          .where('date', isEqualTo: _today)
          .get();

      int maxNumber = 0;
      for (final d in existing.docs) {
        final num = d.data()['orderNumber'] as int? ?? 0;
        if (num > maxNumber) maxNumber = num;
      }
      final nextNumber = maxNumber + 1;

      await _db.collection('queue').add({
        'doctorId': doctorId,
        'date': _today,
        'patientName': patientName,
        'patientPhone': patientPhone,
        'appointmentId': appointmentId,
        'status': 'waiting',
        'orderNumber': nextNumber,
        'isManual': appointmentId == null,
        'createdAt': Timestamp.now(),
      });

      getTodayQueue(doctorId);
    } catch (e) {
      emit(AssistantError(e.toString()));
    }
  }

  // تغيير حالة المريض في القائمة
  Future<void> updateQueueStatus({
    required String queueId,
    required String status,
    required String doctorId,
  }) async {
    try {
      if (!await _canManageWaitingList()) {
        emit(AssistantError('لا توجد صلاحيات لإدارة قائمة الانتظار'));
        return;
      }
      await _db
          .collection('queue')
          .doc(queueId)
          .update({'status': status});
      getTodayQueue(doctorId);
    } catch (e) {
      emit(AssistantError(e.toString()));
    }
  }
  Future<void> removeFromQueue(
      String queueId, String doctorId) async {
    try {
      if (!await _canManageWaitingList()) {
        emit(AssistantError('لا توجد صلاحيات لإدارة قائمة الانتظار'));
        return;
      }
      await _db.collection('queue').doc(queueId).delete();
      getTodayQueue(doctorId);
    } catch (e) {
      emit(AssistantError(e.toString()));
    }
  }
}