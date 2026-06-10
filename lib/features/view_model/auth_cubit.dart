import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/user_model.dart';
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
    try {
      currentUser = null;

      await _auth.signOut();

      emit(AuthInitial());

    } catch (e) {
      emit(AuthError(e.toString()));
    }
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
          'specialization': specialization,
          'licenseNumber': licenseNumber,
          'isVerified': false,
        };
      } else {
        data = {
          'username': username,
          'birthDate': Timestamp.fromDate(birthDate!),
        };
      }

      await _firestore.collection('users').doc(uid).update(data);
      emit(ProfileSaved(role));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  void getCurrentUser() async {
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
}