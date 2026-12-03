// lib/features/medical_profile/view_model/medical_profile_cubit.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/medical_profile_model.dart';


abstract class MedicalProfileState {}
class MedicalProfileInitial extends MedicalProfileState {}
class MedicalProfileLoading extends MedicalProfileState {}
class MedicalProfileSuccess extends MedicalProfileState {
  final MedicalProfileModel profile;
  MedicalProfileSuccess(this.profile);
}
class MedicalProfileSaved extends MedicalProfileState {}
class MedicalProfileError extends MedicalProfileState {
  final String message;
  MedicalProfileError(this.message);
}

class MedicalProfileCubit extends Cubit<MedicalProfileState> {
  MedicalProfileCubit() : super(MedicalProfileInitial());

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  // حفظ الملف الطبي
  void saveMedicalProfile(MedicalProfileModel profile) async {
    emit(MedicalProfileLoading());
    try {
      final uid = _auth.currentUser!.uid;
      await _firestore
          .collection('medical_profiles')
          .doc(uid)
          .set(profile.toJson());
      emit(MedicalProfileSaved());
    } catch (e) {
      emit(MedicalProfileError(e.toString()));
    }
  }

  // جيب الملف الطبي للمريض الحالي
  void getMyMedicalProfile() async {
    emit(MedicalProfileLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final doc = await _firestore
          .collection('medical_profiles')
          .doc(uid)
          .get();

      if (doc.exists) {
        emit(MedicalProfileSuccess(
            MedicalProfileModel.fromJson(doc.data()!)));
      } else {
        emit(MedicalProfileError('لا يوجد ملف طبي'));
      }
    } catch (e) {
      emit(MedicalProfileError(e.toString()));
    }
  }

  // الدكتور يجيب الملف الطبي لمريض معين
  void getPatientMedicalProfile(String patientId) async {
    emit(MedicalProfileLoading());
    try {
      final doc = await _firestore
          .collection('medical_profiles')
          .doc(patientId)
          .get();

      if (doc.exists) {
        emit(MedicalProfileSuccess(
            MedicalProfileModel.fromJson(doc.data()!)));
      } else {
        emit(MedicalProfileError('المريض لم يكمل ملفه الطبي بعد'));
      }
    } catch (e) {
      emit(MedicalProfileError(e.toString()));
    }
  }

  // تحديث الملف الطبي
  void updateMedicalProfile(MedicalProfileModel profile) async {
    emit(MedicalProfileLoading());
    try {
      final uid = _auth.currentUser!.uid;
      await _firestore
          .collection('medical_profiles')
          .doc(uid)
          .update(profile.toJson());
      emit(MedicalProfileSaved());
    } catch (e) {
      emit(MedicalProfileError(e.toString()));
    }
  }
}