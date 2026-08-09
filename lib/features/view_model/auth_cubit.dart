import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'package:shafy/utils/cloudinary_service.dart';
import 'package:shafy/utils/dialog_utils.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(AuthInitial());

  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  UserModel? currentUser;

  void login(String email, String password) async {
    emit(AuthLoading());
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final doc = await _firestore
          .collection('users')
          .doc(credential.user!.uid)
          .get();

      final role = doc.data()?['role'] ?? '';
      currentUser = UserModel.fromJson(doc.data()!, credential.user!.uid);
      emit(AuthSuccess(role));

    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        emit(AuthError('البريد الإلكتروني غير موجود'));
      } else if (e.code == 'wrong-password') {
        emit(AuthError('كلمة المرور غلط'));
      } else if (e.code == 'invalid-credential') {
        emit(AuthError('البريد أو كلمة المرور غلط'));
      } else {
        emit(AuthError(e.message ?? 'حدث خطأ'));
      }
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  void register(String email, String password, String name) async {
    emit(AuthLoading());
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await _firestore
          .collection('users')
          .doc(credential.user!.uid)
          .set({
        'name': name,
        'email': email,
        'role': '',
        'createdAt': Timestamp.now(),
      });

      emit(AuthSuccess(''));
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') {
        emit(AuthError('كلمة المرور ضعيفة'));
      } else if (e.code == 'email-already-in-use') {
        emit(AuthError('البريد الإلكتروني مستخدم بالفعل'));
      } else {
        emit(AuthError(e.message ?? 'حدث خطأ'));
      }
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> logout() async {
    DialogUtils.resetLoading();
    currentUser = null;
    emit(AuthInitial());
    await _auth.signOut();
  }

  void saveRole(String role) async {
    emit(AuthLoading());
    try {
      final uid = _auth.currentUser!.uid;
      await _firestore
          .collection('users')
          .doc(uid)
          .update({'role': role});
      emit(AuthSuccess(role));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  void saveProfile({
    required String role,
    String? specialization,
    String? licenseNumber,
    String? username,
    DateTime? birthDate,
  }) async {
    emit(AuthLoading());
    try {
      final uid = _auth.currentUser!.uid;
      Map<String, dynamic> data = {};

      if (role == 'doctor') {
        data = {
          'role': 'doctor', // ← تأكد إن role بيتحفظ
          'specialization': specialization,
          'licenseNumber': licenseNumber,
          'isVerified': false,
        };
      } else {
        data = {
          'role': 'patient', // ← تأكد إن role بيتحفظ
          'username': username,
          'birthDate': Timestamp.fromDate(birthDate!),
        };
      }

      await _firestore.collection('users').doc(uid).update(data);

      // ← جيب البيانات وحدث currentUser
      await getCurrentUser();

      emit(ProfileSaved(role));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> getCurrentUser() async {
    try {
      final uid = _auth.currentUser!.uid;
      final doc = await _firestore
          .collection('users')
          .doc(uid)
          .get();
      currentUser = UserModel.fromJson(doc.data()!, uid);
      emit(AuthSuccess(currentUser!.role));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }
  Future<void> uploadProfilePhoto(File imageFile) async {
    try {
      emit(AuthLoading());
      final uid = _auth.currentUser!.uid;

      // ← رفع على Cloudinary بدل Firebase Storage
      final url = await CloudinaryService.uploadImage(imageFile);

      if (url == null) {
        emit(AuthError('فشل رفع الصورة، حاول مرة أخرى'));
        return;
      }

      await _firestore
          .collection('users')
          .doc(uid)
          .update({'photoUrl': url});

      currentUser = currentUser?.copyWith(photoUrl: url);
      emit(AuthSuccess(currentUser!.role));
    } catch (e) {
      emit(AuthError('فشل رفع الصورة: ${e.toString()}'));
    }
  }


  Future<void> updateSummary(String summary) async {
    try {
      final uid = _auth.currentUser!.uid;

      await _firestore
          .collection('users')
          .doc(uid)
          .update({'summary': summary});

      currentUser = UserModel(
        uid: currentUser!.uid,
        ratingCount: currentUser!.ratingCount,
        linkedDoctorId: currentUser!.linkedDoctorId,
        linkedDoctorName: currentUser!.linkedDoctorName,
        name: currentUser!.name,
        email: currentUser!.email,
        role: currentUser!.role,
        photoUrl: currentUser!.photoUrl,
        specialization: currentUser!.specialization,
        licenseNumber: currentUser!.licenseNumber,
        summary: summary, // ← الجديد
        isVerified: currentUser!.isVerified,
        username: currentUser!.username,
        birthDate: currentUser!.birthDate,
        phone: currentUser!.phone,
      );

      emit(AuthSuccess(currentUser!.role));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }
  Future<void> updateClinicInfo({
    required String address,
    required double price,
  }) async {
    try {
      final uid = _auth.currentUser!.uid;
      await _firestore.collection('users').doc(uid).update({
        'clinicAddress': address,
        'consultationPrice': price,
      });
      currentUser = UserModel(
        uid: currentUser!.uid,
        name: currentUser!.name,
        email: currentUser!.email,
        role: currentUser!.role,
        photoUrl: currentUser!.photoUrl,
        specialization: currentUser!.specialization,
        licenseNumber: currentUser!.licenseNumber,
        summary: currentUser!.summary,
        isVerified: currentUser!.isVerified,
        username: currentUser!.username,
        birthDate: currentUser!.birthDate,
        phone: currentUser!.phone,
        clinicAddress: address,
        consultationPrice: price,
        rating: currentUser!.rating,
        ratingCount: currentUser!.ratingCount,
        linkedDoctorId: currentUser!.linkedDoctorId,
        linkedDoctorName: currentUser!.linkedDoctorName,


      );
      emit(AuthSuccess(currentUser!.role));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

}