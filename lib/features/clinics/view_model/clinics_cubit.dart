// lib/features/clinics/view_model/clinics_cubit.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/clinics/model/doctor_clinic_model.dart';

abstract class ClinicsState {}

class ClinicsInitial extends ClinicsState {}

class ClinicsLoading extends ClinicsState {}

class ClinicsLoaded extends ClinicsState {
  final List<DoctorClinicModel> clinics;
  ClinicsLoaded(this.clinics);
}

class ClinicsError extends ClinicsState {
  final String message;
  ClinicsError(this.message);
}

String _friendlyError(Object e) {
  final s = e.toString();
  if (s.contains('permission-denied')) {
    return 'الـ Firestore Rules رفضت العملية (permission-denied). '
        'اتأكد إن قواعد doctorClinics منشورة وإن حسابك دكتور مستقل ومفعّل.';
  }
  return s;
}

const Map<String, String> kDayNamesAr = {
  'Saturday': 'السبت',
  'Sunday': 'الأحد',
  'Monday': 'الاثنين',
  'Tuesday': 'الثلاثاء',
  'Wednesday': 'الأربعاء',
  'Thursday': 'الخميس',
  'Friday': 'الجمعة',
};

class ClinicsCubit extends Cubit<ClinicsState> {
  static const int maxClinics = 2;

  ClinicsCubit() : super(ClinicsInitial());

  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('doctorClinics');

  Future<List<DoctorClinicModel>> _fetch(String doctorId) async {
    final snap = await _col.where('doctorId', isEqualTo: doctorId).get();
    final list = snap.docs
        .map((d) => DoctorClinicModel.fromJson(d.data(), d.id))
        .toList();
    list.sort((a, b) => (a.createdAt ?? DateTime(2000))
        .compareTo(b.createdAt ?? DateTime(2000)));
    return list;
  }

  /// عيادات دكتور معيّن (للمريض والدكتور).
  Future<List<DoctorClinicModel>> clinicsOf(String doctorId,
      {bool onlyActive = true}) async {
    final all = await _fetch(doctorId);
    return onlyActive ? all.where((c) => c.isActive).toList() : all;
  }

  Future<void> load() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      emit(ClinicsError('لازم تسجل دخول الأول'));
      return;
    }
    emit(ClinicsLoading());
    try {
      emit(ClinicsLoaded(await _fetch(uid)));
    } catch (e) {
      emit(ClinicsError(e.toString()));
    }
  }

  /// بيرجّع null لو نجح، أو رسالة الخطأ.
  Future<String?> save(DoctorClinicModel clinic) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return 'لازم تسجل دخول الأول';

    if (clinic.name.trim().isEmpty) return 'اكتب اسم العيادة';
    if (clinic.consultationFee <= 0) return 'اكتب سعر الكشف';
    if (clinic.workingDays.isEmpty) return 'اختار يوم شغل واحد على الأقل';
    final timeErr = _validateTimes(clinic);
    if (timeErr != null) return timeErr;

    try {
      final current = await _fetch(uid);
      final loadedCount =
          state is ClinicsLoaded ? (state as ClinicsLoaded).clinics.length : 0;

      if (clinic.id.isEmpty &&
          (current.length >= maxClinics || loadedCount >= maxClinics)) {
        return 'الحد الأقصى المسموح به هو عيادتين فقط لكل دكتور';
      }

      if (clinic.isActive) {
        final clash = _findOverlap(
          clinic,
          current.where((c) => c.id != clinic.id && c.isActive),
        );
        if (clash != null) return clash;
      }

      final data = clinic.toJson()..['doctorId'] = uid;
      if (clinic.id.isEmpty) {
        data['createdAt'] = FieldValue.serverTimestamp();
        await _col.add(data);
      } else {
        data.remove('createdAt');
        await _col.doc(clinic.id).update(data);
      }

      await _syncUserFromClinics(uid);
      await load();
      return null;
    } catch (e) {
      return _friendlyError(e);
    }
  }

  /// بيحوّل بيانات الدكتور القديمة (سعر + عنوان + جدول) لعيادة جاهزة،
  /// عشان الدكتور ميعيدش كتابتها. بيرجّع null لو نجح، أو رسالة الخطأ.
  Future<String?> migrateLegacy() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return 'لازم تسجل دخول الأول';
    try {
      final u = (await _db.collection('users').doc(uid).get()).data() ?? {};
      final old =
      await _db.collection('doctors').doc(uid).collection('schedule').get();

      final schedule = DoctorClinicModel.emptySchedule();
      for (final d in old.docs) {
        if (schedule.containsKey(d.id)) {
          schedule[d.id] = ClinicDaySchedule.fromJson(d.data());
        }
      }

      final fee = (u['consultationPrice'] ?? 0).toDouble();
      final hasDays = schedule.values.any((d) => d.isWorking);
      if (fee <= 0 || !hasDays) {
        return 'بياناتك القديمة ناقصة (السعر أو المواعيد). ضيف العيادة يدوي.';
      }

      final rawName = (u['clinicName'] ?? '').toString().trim();
      return save(DoctorClinicModel(
        id: '',
        doctorId: uid,
        name: rawName.isNotEmpty ? rawName : 'عيادتي',
        governorate: (u['governorate'] ?? '').toString(),
        area: (u['area'] ?? '').toString(),
        address: (u['clinicAddress'] ?? '').toString(),
        consultationFee: fee,
        schedule: schedule,
      ));
    } catch (e) {
      return _friendlyError(e);
    }
  }

  /// مفيش حذف نهائي: الحجوزات القديمة بتشاور على clinicId.
  Future<String?> setActive(DoctorClinicModel clinic, bool active) =>
      save(clinic.copyWith(isActive: active));

  // ───────────── helpers ─────────────
  int _minutes(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  /// وقت النهاية لازم يبقى بعد البداية في كل يوم شغال.
  String? _validateTimes(DoctorClinicModel clinic) {
    for (final day in clinic.workingDays) {
      final d = clinic.dayOf(day);
      if (_minutes(d.endTime) <= _minutes(d.startTime)) {
        return 'وقت النهاية لازم يكون بعد البداية يوم ${kDayNamesAr[day]}';
      }
    }
    return null;
  }

  /// الدكتور ميقدرش يبقى في عيادتين في نفس الوقت. العيادتين مسموحين
  /// طالما مواعيدهم مش بتتداخل (أيام مختلفة، أو نفس اليوم بأوقات مختلفة).
  String? _findOverlap(
      DoctorClinicModel clinic, Iterable<DoctorClinicModel> others) {
    for (final other in others) {
      for (final day in DoctorClinicModel.dayKeys) {
        final a = clinic.dayOf(day);
        final b = other.dayOf(day);
        if (!a.isWorking || !b.isWorking) continue;
        final aStart = _minutes(a.startTime), aEnd = _minutes(a.endTime);
        final bStart = _minutes(b.startTime), bEnd = _minutes(b.endTime);
        if (aStart < bEnd && bStart < aEnd) {
          return 'مواعيد العيادة دي بتتداخل مع عيادة "${other.name}" '
              'يوم ${kDayNamesAr[day]}: "${other.name}" شغالة من ${b.startTime} '
              'لـ ${b.endTime}، وإنت مختار من ${a.startTime} لـ ${a.endTime}. '
              'غيّر اليوم أو الوقت.';
        }
      }
    }
    return null;
  }

  /// بنزامن بيانات العيادات النشطة على users/{uid}:
  /// - أقل سعر (minFee + consultationPrice) للبحث والكارت
  /// - العنوان (area/governorate/clinicAddress) من أول عيادة نشطة
  /// - كل المواقع (clinicLocations) لو عنده أكتر من عيادة
  Future<void> _syncUserFromClinics(String uid) async {
    final all = await _fetch(uid);
    final active = all.where((c) => c.isActive).toList();
    final fee = DoctorClinicModel.minFeeOf(all);

    final locations = <String>[];
    final areas = <String>{};
    final govs = <String>{};
    for (final c in active) {
      final short = c.shortLocation;
      if (short.isNotEmpty) {
        locations.add(short);
      } else if (c.address.trim().isNotEmpty) {
        locations.add(c.address.trim());
      }
      if (c.area.trim().isNotEmpty) areas.add(c.area.trim());
      if (c.governorate.trim().isNotEmpty) govs.add(c.governorate.trim());
    }

    final primary = active.isNotEmpty ? active.first : null;
    final data = <String, dynamic>{
      'minFee': fee ?? FieldValue.delete(),
      'consultationPrice': fee ?? 0,
      'clinicLocations': locations,
      'clinicAreas': areas.toList(),
      'clinicGovernorates': govs.toList(),
    };
    if (primary != null) {
      data['governorate'] = primary.governorate;
      data['area'] = primary.area;
      data['clinicAddress'] = primary.address;
    }

    await _db.collection('users').doc(uid).update(data);
  }
}


// ───────────── helpers للشاشات اللي مفيش عندها ClinicsCubit ─────────────

/// عيادات دكتور معيّن (مرتبة بالاسم).
Future<List<DoctorClinicModel>> fetchDoctorClinics(String doctorId,
    {bool onlyActive = true}) async {
  final snap = await FirebaseFirestore.instance
      .collection('doctorClinics')
      .where('doctorId', isEqualTo: doctorId)
      .get();
  final list = snap.docs
      .map((d) => DoctorClinicModel.fromJson(d.data(), d.id))
      .toList()
    ..sort((a, b) => a.name.compareTo(b.name));
  return onlyActive ? list.where((c) => c.isActive).toList() : list;
}

/// نطاق عيادات المساعد الحالي. فاضي = كل العيادات (أو المستخدم مش مساعد).
Future<List<String>> fetchMyClinicScope() async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return [];
  final d =
      (await FirebaseFirestore.instance.collection('users').doc(uid).get())
          .data() ??
          {};
  if ((d['role'] ?? '').toString().toLowerCase() != 'assistant') return [];
  return List<String>.from(d['assignedClinicIds'] ?? const []);
}