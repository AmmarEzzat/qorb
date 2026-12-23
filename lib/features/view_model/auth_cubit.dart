import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/core/repositories/account_repository.dart';
import 'package:shafy/core/server/collections.dart';
import 'package:shafy/core/storage/cloudinary_service.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'package:shafy/utils/dialog_utils.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(AuthInitial());

  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  UserModel? currentUser;

  Future<void> login(String email, String password) async {
    emit(AuthLoading());
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final credential = await _auth.signInWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );

      final doc = await _firestore
          .collection(AppCollections.users)
          .doc(credential.user!.uid)
          .get();

      final data = doc.data();
      if (data == null) {
        if (!isClosed) emit(AuthError('لم يتم العثور على بيانات المستخدم في قاعدة البيانات.'));
        return;
      }

      if (data['isDeleted'] == true) {
        // Keep session so HomeDecider can show deletion reason + re-register CTA.
        currentUser = UserModel.fromJson(data, credential.user!.uid);
        if (!isClosed) emit(AuthSuccess(data['role'] ?? ''));
        return;
      }

      final role = data['role'] ?? '';
      currentUser = UserModel.fromJson(data, credential.user!.uid);
      if (!isClosed) emit(AuthSuccess(role));

    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseAuthException during login: code=${e.code}, message=${e.message}');
      final errMessage = (e.message ?? '').toUpperCase();
      final errCode = e.code.toLowerCase();

      if (!isClosed) {
        if (errCode == 'user-not-found' || errMessage.contains('USER-NOT-FOUND') || errMessage.contains('USER_NOT_FOUND')) {
          emit(AuthError('البريد الإلكتروني غير موجود'));
        } else if (errCode == 'wrong-password' || errMessage.contains('WRONG-PASSWORD') || errMessage.contains('WRONG_PASSWORD')) {
          emit(AuthError('كلمة المرور غلط'));
        } else if (errCode == 'invalid-credential' || errMessage.contains('INVALID-CREDENTIAL') || errMessage.contains('INVALID_LOGIN_CREDENTIALS')) {
          emit(AuthError('البريد أو كلمة المرور غلط'));
        } else if (errCode == 'too-many-requests' || errMessage.contains('TOO_MANY_ATTEMPTS')) {
          emit(AuthError('تم تجاوز عدد المحاولات المسموح به، يرجى الانتظار قليلاً ثم المحاولة مرة أخرى. ⏳'));
        } else if (errCode.contains('request') || errMessage.contains('REQUEST') || errMessage.contains('BLOCKED')) {
          emit(AuthError('يرجى التحقق من اتصال الإنترنت أو إغلاق تطبيقات منع الإعلانات. 📶'));
        } else {
          emit(AuthError('البريد الإلكتروني أو كلمة المرور غير صحيحة. 🔑'));
        }
      }
    } on FirebaseException catch (e) {
      if (!isClosed) emit(AuthError(DialogUtils.getFriendlyErrorMessage(e)));
    } catch (e) {
      if (!isClosed) emit(AuthError(DialogUtils.getFriendlyErrorMessage(e)));
    }
  }

  Future<void> register(String email, String password, String name) async {
    emit(AuthLoading());
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final credential = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );

      try {
        await _firestore
            .collection(AppCollections.users)
            .doc(credential.user!.uid)
            .set({
          'name': name,
          'email': normalizedEmail,
          'role': '',
          'profileCompleted': false,
          'createdAt': Timestamp.now(),
          'isDeleted': false,
          'isApproved': false,
          'isActive': true,
          'subscriptionActive': false,
          'applicationStatus': 'pending',
        }, SetOptions(merge: true));
      } catch (e) {
        // ما نسيبش حساب Auth من غير مستند: نمسحه عشان المستخدم يقدر يحاول تاني
        try {
          await credential.user?.delete();
        } catch (_) {}
        rethrow;
      }

      if (!isClosed) emit(AuthSuccess(''));
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseAuthException during register: code=${e.code}, message=${e.message}');
      final errMessage = (e.message ?? '').toUpperCase();
      final errCode = e.code.toLowerCase();

      if (!isClosed) {
        if (errCode == 'weak-password' || errMessage.contains('WEAK-PASSWORD') || errMessage.contains('WEAK_PASSWORD')) {
          emit(AuthError('كلمة المرور ضعيفة'));
        } else if (errCode == 'email-already-in-use' || errMessage.contains('EMAIL-ALREADY-IN-USE') || errMessage.contains('EMAIL_ALREADY_IN_USE')) {
          emit(AuthError('البريد الإلكتروني مستخدم بالفعل'));
        } else {
          emit(AuthError(e.message ?? 'حدث خطأ أثناء التسجيل'));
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
      await _firestore
          .collection(AppCollections.users)
          .doc(uid)
          .set({'role': role}, SetOptions(merge: true));
      if (!isClosed) emit(AuthSuccess(role));
    } catch (e) {
      if (!isClosed) emit(AuthError(e.toString()));
    }
  }

  /// حفظ بيانات الدكتور / المريض بعد التسجيل.
  ///
  /// ⚠️ مهم: الدالة دي مبتكتبش أي حقل من الحقول المحمية
  /// (role, isVerified, isApproved, isActive, subscriptionActive,
  /// subscriptionEndDate, applicationStatus, isDeleted). الـ rules بتعتبر كتابتها
  /// تعديل محمي وبترفضه بـ permission-denied، وقيمها الافتراضية اتكتبت أصلًا
  /// في register(). كانت بتكتب isVerified:false (حقل جديد) وده اللي كان بيوقف
  /// "متابعة" عند الدكتور.
  Future<void> saveProfile({
    required String role,
    String? specialization,
    String? licenseNumber,
    String? username,
    DateTime? birthDate,
    String? phone,
    String? governorate,
    String? area,
    String? clinicName,
    String? verificationDocUrl,
  }) async {
    emit(AuthLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final Map<String, dynamic> data;

      if (role == 'doctor') {
        data = {
          'specialization': specialization,
          'licenseNumber': licenseNumber,
          'phone': phone,
          'governorate': governorate,
          'area': area,
          'clinicName': clinicName,
          'verificationDocUrl': verificationDocUrl,
          'profileCompleted': true,
          // listedInDoctorSearch مش بنكتبه هنا: غيابه = ظاهر في البحث، والدكتور
          // بيظهر أول ما الإدارة تعتمده (isApproved). كتابته false كانت بتخبّي
          // الدكتور المعتمد عن المرضى.
        };
      } else {
        data = {
          'username': username,
          'phone': phone,
          'birthDate': birthDate != null ? Timestamp.fromDate(birthDate) : null,
          'profileCompleted': true,
        };
      }

      await _firestore
          .collection(AppCollections.users)
          .doc(uid)
          .set(data, SetOptions(merge: true));

      await getCurrentUser();
      if (!isClosed) emit(ProfileSaved(role));
    } catch (e) {
      if (!isClosed) {
        emit(AuthError(
          e.toString().contains('permission-denied')
              ? 'مش مسموح بحفظ البيانات دلوقتي (permission-denied). '
              'لو بتكرر، ابعت الرسالة دي للدعم الفني.'
              : DialogUtils.getFriendlyErrorMessage(e),
        ));
      }
    }
  }

  Future<void> getCurrentUser() async {
    try {
      final uid = _auth.currentUser!.uid;
      final doc = await _firestore.collection(AppCollections.users).doc(uid).get();
      final data = doc.data()!;

      final alreadyComplete = data['profileCompleted'] == true ||
          (data['role'] == 'doctor' &&
              (data['specialization']?.toString().isNotEmpty ?? false) &&
              (data['licenseNumber']?.toString().isNotEmpty ?? false)) ||
          (data['role'] == 'patient' &&
              (data['username']?.toString().isNotEmpty ?? false) &&
              data['birthDate'] != null);

      if (alreadyComplete && data['profileCompleted'] != true) {
        await _firestore.collection(AppCollections.users).doc(uid)
            .set({'profileCompleted': true}, SetOptions(merge: true));
        data['profileCompleted'] = true;
      }

      currentUser = UserModel.fromJson(data, uid);
      if (!isClosed) emit(AuthSuccess(currentUser!.role));
    } catch (e) {
      if (!isClosed) emit(AuthError(e.toString()));
    }
  }

  Future<void> uploadProfilePhoto(dynamic imageFile) async {
    try {
      if (!isClosed) emit(AuthLoading());
      final uid = _auth.currentUser!.uid;
      final url = await CloudinaryService.uploadImage(imageFile);

      if (url == null) {
        if (!isClosed) emit(AuthError('فشل رفع الصورة، حاول مرة أخرى'));
        return;
      }

      await _firestore
          .collection(AppCollections.users)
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
          .collection(AppCollections.users)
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
          .collection(AppCollections.users)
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
      await _firestore.collection(AppCollections.users).doc(uid).update({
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

  /// Soft-deletes the account (archives reason) then removes Firebase Auth user
  /// so the same email can register again.
  Future<void> deleteOwnAccount({
    String reason = 'حذف الحساب بطلب من المستخدم',
  }) async {
    emit(AuthLoading());
    try {
      await AccountRepository().deleteOwnAccount(reason: reason);
      currentUser = null;
      if (!isClosed) emit(AuthInitial());
    } on FirebaseAuthException catch (e) {
      if (!isClosed) {
        if (e.code == 'requires-recent-login') {
          emit(AuthError(
            'لأمان حسابك، سجّل الدخول مرة أخرى ثم أعد محاولة حذف الحساب.',
          ));
        } else {
          emit(AuthError(e.message ?? 'تعذر حذف الحساب'));
        }
      }
    } catch (e) {
      if (!isClosed) emit(AuthError(DialogUtils.getFriendlyErrorMessage(e)));
    }
  }
}