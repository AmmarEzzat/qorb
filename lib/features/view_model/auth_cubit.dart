import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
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
      final normalizedEmail = email.trim().toLowerCase();
      final credential = await _auth.signInWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      debugPrint('========== LOGIN ==========');
      debugPrint('LOGIN UID => ${credential.user?.uid}');
      debugPrint('LOGIN EMAIL => ${credential.user?.email}');
      debugPrint(
        'LOGIN PROJECT => ${Firebase.app().options.projectId}',
      );
      final doc = await _firestore
          .collection('users')
          .doc(credential.user!.uid)
          .get();

      final role = doc.data()?['role'] ?? '';
      currentUser = UserModel.fromJson(doc.data()!, credential.user!.uid);
      if (!isClosed) emit(AuthSuccess(role));

    } on FirebaseAuthException catch (e) {
      if (!isClosed) {
        if (e.code == 'user-not-found') {
          emit(AuthError('البريد الإلكتروني غير موجود'));
        } else if (e.code == 'wrong-password') {
          emit(AuthError('كلمة المرور غلط'));
        } else if (e.code == 'invalid-credential') {
          emit(AuthError('البريد أو كلمة المرور غلط'));
        } else {
          emit(AuthError(e.message ?? 'حدث خطأ'));
        }
      }
    } catch (e) {
      if (!isClosed) emit(AuthError(e.toString()));
    }
  }

  void register(String email, String password, String name) async {
    emit(AuthLoading());
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final credential = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );

      // نستخدم set(merge:true) هنا كمان بدل set() العادي، عشان لو
      // حصل أي محاولة تسجيل تانية (نادر لكن ممكن) متبقاش بتمسح بيانات
      // كتبت قبل كده على نفس الـ uid.
      await _firestore
          .collection('users')
          .doc(credential.user!.uid)
          .set({
        'name': name,
        'email': normalizedEmail,
        'role': '',
        'profileCompleted': false, // ← العلم الأساسي لحل مشكلة نص التسجيل
        'createdAt': Timestamp.now(),
      }, SetOptions(merge: true));

      if (!isClosed) emit(AuthSuccess(''));
    } on FirebaseAuthException catch (e) {
      if (!isClosed) {
        if (e.code == 'weak-password') {
          emit(AuthError('كلمة المرور ضعيفة'));
        } else if (e.code == 'email-already-in-use') {
          emit(AuthError('البريد الإلكتروني مستخدم بالفعل'));
        } else {
          emit(AuthError(e.message ?? 'حدث خطأ'));
        }
      }
    } catch (e) {
      if (!isClosed) emit(AuthError(e.toString()));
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
      // set(merge:true) بدل update(): لو حصل كراش قبل ما وثيقة المستخدم
      // تتعمل أصلاً في register()، update() كانت هترمي Error هنا.
      // set(merge:true) بيشتغل في الحالتين (الوثيقة موجودة أو لأ) من غير
      // ما يمسح أي حقل تاني موجود بالفعل.
      await _firestore
          .collection('users')
          .doc(uid)
          .set({'role': role}, SetOptions(merge: true));
      if (!isClosed) emit(AuthSuccess(role));
    } catch (e) {
      if (!isClosed) emit(AuthError(e.toString()));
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
          'role': 'doctor',
          'specialization': specialization,
          'licenseNumber': licenseNumber,
          'isVerified': false,
          'profileCompleted': true, // ← البروفايل خلص فعليًا هنا
          'listedInDoctorSearch': true, // عيادة مستقلة تظهر في البحث
        };
      } else {
        data = {
          'role': 'patient',
          'username': username,
          'birthDate': Timestamp.fromDate(birthDate!),
          'profileCompleted': true, // ← البروفايل خلص فعليًا هنا
        };
      }

      // set(merge:true) بدل update(): نفس سبب saveRole بالظبط —
      // بيحمينا لو الكراش حصل قبل كده وحتى وثيقة الـ role الأساسية
      // معملتش set نهائي.
      await _firestore
          .collection('users')
          .doc(uid)
          .set(data, SetOptions(merge: true));

      // ← جيب البيانات وحدث currentUser
      await getCurrentUser();

      if (!isClosed) emit(ProfileSaved(role));
    } catch (e) {
      if (!isClosed) emit(AuthError(e.toString()));
    }
  }

  Future<void> getCurrentUser() async {
    try {
      final uid = _auth.currentUser!.uid;
      final doc = await _firestore.collection('users').doc(uid).get();
      final data = doc.data()!;

      // إصلاح ذاتي: حساب قديم عنده بيانات كاملة فعليًا بس علم
      // profileCompleted متسجلش وقتها لإنه اتسجل قبل إضافة الحقل ده
      final alreadyComplete = data['profileCompleted'] == true ||
          (data['role'] == 'doctor' &&
              (data['specialization']?.toString().isNotEmpty ?? false) &&
              (data['licenseNumber']?.toString().isNotEmpty ?? false)) ||
          (data['role'] == 'patient' &&
              (data['username']?.toString().isNotEmpty ?? false) &&
              data['birthDate'] != null);

      if (alreadyComplete && data['profileCompleted'] != true) {
        await _firestore.collection('users').doc(uid)
            .set({'profileCompleted': true}, SetOptions(merge: true));
        data['profileCompleted'] = true;
      }

      currentUser = UserModel.fromJson(data, uid);
      if (!isClosed) emit(AuthSuccess(currentUser!.role));
    } catch (e) {
      if (!isClosed) emit(AuthError(e.toString()));
    }
  }
  Future<void> uploadProfilePhoto(File imageFile) async {
    try {
      if (!isClosed) emit(AuthLoading());
      final uid = _auth.currentUser!.uid;

      // ← رفع على Cloudinary بدل Firebase Storage
      final url = await CloudinaryService.uploadImage(imageFile);

      if (url == null) {
        if (!isClosed) emit(AuthError('فشل رفع الصورة، حاول مرة أخرى'));
        return;
      }

      await _firestore
          .collection('users')
          .doc(uid)
          .update({'photoUrl': url});

      currentUser = currentUser?.copyWith(photoUrl: url);
      if (!isClosed) emit(AuthSuccess(currentUser!.role));
    } catch (e) {
      if (!isClosed) emit(AuthError('فشل رفع الصورة: ${e.toString()}'));
    }
  }

  Future<void> updatePhotoUrl(String url) async {
    try {
      if (!isClosed) emit(AuthLoading());
      final uid = _auth.currentUser!.uid;

      await _firestore
          .collection('users')
          .doc(uid)
          .update({'photoUrl': url});

      currentUser = currentUser?.copyWith(photoUrl: url);
      if (!isClosed) emit(AuthSuccess(currentUser!.role));
    } catch (e) {
      if (!isClosed) emit(AuthError('فشل تحديث الصورة: ${e.toString()}'));
    }
  }


  Future<void> updateSummary(String summary) async {
    try {
      final uid = _auth.currentUser!.uid;

      await _firestore
          .collection('users')
          .doc(uid)
          .update({'summary': summary});

      currentUser = currentUser?.copyWith(summary: summary);

      if (!isClosed) emit(AuthSuccess(currentUser!.role));
    } catch (e) {
      if (!isClosed) emit(AuthError(e.toString()));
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

      currentUser = currentUser?.copyWith(
        clinicAddress: address,
        consultationPrice: price,
      );

      if (!isClosed) emit(AuthSuccess(currentUser!.role));
    } catch (e) {
      if (!isClosed) emit(AuthError(e.toString()));
    }
  }

}