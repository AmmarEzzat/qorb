// lib/features/assistant/view_model/assistant_cubit.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/assistant/model/assistnt_model.dart';
import 'package:shafy/features/clinics/model/doctor_clinic_model.dart';
import 'package:shafy/features/clinics/view_model/clinics_cubit.dart'
    show fetchMyClinicScope;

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
    List<String> assignedClinicIds = const [],
  }) async {
    emit(AssistantLoading());
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final doctorUid = _auth.currentUser!.uid;

      // (اتشال فحص دعوات الدكاترة التانيين: الـ rules بتمنعه. الأسيستنت المرتبط بدكتور تاني
      //  مش هيقدر يقبل الدعوة أصلاً لأن دوره 'assistant')

      // التحقق من وجود دعوة "معلقة" من نفس الدكتور (منع التكرار من نفس الشخص)
      final sameDoctorInvite = await _db
          .collection('invitations')
          .where('assistantEmail', isEqualTo: normalizedEmail)
          .where('doctorId', isEqualTo: doctorUid)
          .where('status', isEqualTo: 'pending')
          .get();

      if (sameDoctorInvite.docs.isNotEmpty) {
        emit(AssistantError('لقد قمت بالفعل بإرسال دعوة لهذا الشخص وهي بانتظار الرد.'));
        return;
      }

      // (اتشال البحث في users بالإيميل: الـ rules بتمنعه)

      final doctorDoc = await _db
          .collection('users').doc(doctorUid).get();
      final doctorName = doctorDoc.data()?['name'] ?? '';

      // حفظ الـ invitation
      await _db.collection('invitations').add({
        'doctorId': doctorUid,
        'doctorName': doctorName,
        'assistantName': name,
        'assistantEmail': normalizedEmail,
        'assistantPhone': phone,
        'permissions': permissions.toJson(),
        'assignedClinicIds': assignedClinicIds,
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
          'assignedClinicIds': FieldValue.delete(),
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

  String _friendly(Object e) => e.toString().contains('permission-denied')
      ? 'الـ Firestore Rules رفضت الحفظ (permission-denied). '
          'اتأكد إن قواعد assignedClinicIds منشورة.'
      : e.toString();

// ← تحديث صلاحيات الأسيستنت بعد التسجيل
  Future<bool> updateAssistantPermissions({
    required String invitationId,
    required AssistantPermissions permissions,
    List<String>? assignedClinicIds,
  }) async {
    emit(AssistantLoading());
    try {
      // ← حدث الـ invitation
      await _db.collection('invitations').doc(invitationId).update({
        'permissions': permissions.toJson(),
        if (assignedClinicIds != null) 'assignedClinicIds': assignedClinicIds,
      });

      // ← جيب الـ assistantUid
      final invDoc = await _db
          .collection('invitations')
          .doc(invitationId)
          .get();
      final assistantUid = invDoc.data()?['assistantUid'];

      // ← حدث الـ user document فوراً
      // StreamBuilder في AssistantHomeScreen هيحس بالتغيير
      if (assistantUid != null) {
        await _db.collection('users').doc(assistantUid).update({
          'permissions': permissions.toJson(),
          if (assignedClinicIds != null) 'assignedClinicIds': assignedClinicIds,
        });
      }

      emit(AssistantAdded());
      await getAssistants();
      return true;
    } catch (e) {
      emit(AssistantError(_friendly(e)));
      return false;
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
        'assignedClinicIds': List<String>.from(data['assignedClinicIds'] ?? const []),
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

  // المساعد يرفض الدعوة
  Future<void> declineAssistantInvitation(String invitationId) async {
    try {
      await _db.collection('invitations')
          .doc(invitationId)
          .update({'status': 'declined'});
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

      // مساعد متحدد له عيادات: يشوف قايمتها بس. فاضي = الكل.
      final scope = await fetchMyClinicScope();
      final queue = result.docs
          .map((d) => QueueModel.fromJson(d.data(), d.id))
          .where((q) =>
              scope.isEmpty ||
              (q.clinicId != null && scope.contains(q.clinicId)))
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
        if (data['clinicId'] != null) 'clinicId': data['clinicId'],
        if (data['clinicName'] != null) 'clinicName': data['clinicName'],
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
    DoctorClinicModel? clinic,
  }) async {
    try {
      if (!await _canManageWaitingList()) {
        emit(AssistantError('لا توجد صلاحيات لإدارة قائمة الانتظار'));
        return;
      }

      String? finalAptId = appointmentId;

      // ← جديد: لو ملوش موعد (إضافة يدوية)، ننشئ له سجل موعد عشان يظهر للمؤسسة
      if (finalAptId == null) {
        final doctorDoc = await _db.collection('users').doc(doctorId).get();
        final dData = doctorDoc.data() ?? {};
        final orgId = dData['organizationId'] as String?;

        Map<String, dynamic>? assignment;
        String? assignmentId;

        if (orgId != null) {
          final assignSnap = await _db.collection('doctorClinicAssignments')
              .where('doctorId', isEqualTo: doctorId)
              .where('organizationId', isEqualTo: orgId)
              .limit(1)
              .get();
          if (assignSnap.docs.isNotEmpty) {
            assignment = assignSnap.docs.first.data();
            assignmentId = assignSnap.docs.first.id;
          }
        }

        final aptRef = await _db.collection('appointments').add({
          'doctorId': doctorId,
          'doctorName': dData['name'] ?? '',
          'doctorSpecialization': dData['specialization'] ?? '',
          'patientId': 'walk-in_${DateTime.now().millisecondsSinceEpoch}',
          'patientName': patientName,
          'patientPhone': patientPhone,
          'date': _today,
          'time': 'حجز يدوي',
          'status': 'confirmed',
          'notes': 'أضيف بواسطة العيادة',
          'createdAt': Timestamp.now(),
          if (orgId != null) 'organizationId': orgId,
          if (assignment != null) ...{
            'branchId': assignment['branchId'],
            'branchName': assignment['branchName'],
            'clinicId': assignment['clinicId'],
            'clinicName': assignment['clinicName'],
            'assignmentId': assignmentId,
            'consultationFee': assignment['consultationFee'],
          },
          if (assignment == null && clinic != null) ...{
            'clinicId': clinic.id,
            'clinicName': clinic.name,
            'consultationFee': clinic.consultationFee,
          },
        });
        finalAptId = aptRef.id;

        // تحديث إحصائيات المؤسسة
        if (assignment != null && assignment['clinicId'] != null) {
          await _bumpClinicDailyStats(
            clinicId: assignment['clinicId'],
            branchId: assignment['branchId'],
            organizationId: orgId,
            date: _today,
            appointmentsDelta: 1,
            waitingDelta: 1,
          );
        }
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
        'appointmentId': finalAptId,
        'status': 'waiting',
        'orderNumber': nextNumber,
        'isManual': true,
        if (clinic != null) 'clinicId': clinic.id,
        if (clinic != null) 'clinicName': clinic.name,
        'createdAt': Timestamp.now(),
      });

      getTodayQueue(doctorId);
    } catch (e) {
      emit(AssistantError(e.toString()));
    }
  }

  Future<void> _bumpClinicDailyStats({
    required String clinicId,
    String? branchId,
    String? organizationId,
    required String date,
    int appointmentsDelta = 0,
    int waitingDelta = 0,
  }) async {
    try {
      final ref = _db.collection('clinicDailyStats').doc('${clinicId}_$date');
      await _db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        final data = snap.data() ?? {};
        tx.set(ref, {
          'clinicId': clinicId,
          if (branchId != null) 'branchId': branchId,
          if (organizationId != null) 'organizationId': organizationId,
          'date': date,
          'appointmentsCount':
          (data['appointmentsCount'] as num? ?? 0) + appointmentsDelta,
          'waitingCount': (data['waitingCount'] as num? ?? 0) + waitingDelta,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });
    } catch (_) {}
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

      // ← تحديث الحالة في الـ Queue
      await _db
          .collection('queue')
          .doc(queueId)
          .update({'status': status});

      // ← مزامنة الحالة مع سجل المواعيد (Appointments)
      final queueDoc = await _db.collection('queue').doc(queueId).get();
      final aptId = queueDoc.data()?['appointmentId'] as String?;

      if (aptId != null) {
        String? aptStatus;
        if (status == 'in_consultation') aptStatus = 'in_consultation';
        if (status == 'done') aptStatus = 'completed';
        if (status == 'absent') aptStatus = 'cancelled';

        if (aptStatus != null) {
          await _db.collection('appointments').doc(aptId).update({
            'status': aptStatus,
          });

          // تحرير قفل الموعد فوراً عند الغياب أو الإلغاء لإتاحته لمريض آخر
          if (aptStatus == 'cancelled') {
            final aptDoc = await _db.collection('appointments').doc(aptId).get();
            if (aptDoc.exists) {
              final data = aptDoc.data() ?? {};
              final date = data['date'] as String? ?? '';
              final time = data['time'] as String? ?? '';
              final docId = data['doctorId'] as String? ?? doctorId;

              if (date.isNotEmpty && time.isNotEmpty && docId.isNotEmpty) {
                final slotLockId = '${date}_${time.replaceAll(':', '-')}';
                await _db
                    .collection('doctors')
                    .doc(docId)
                    .collection('booked_slots')
                    .doc(slotLockId)
                    .delete();
              }
            }
          }
        }
      }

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