// lib/features/rating/rating_cubit.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

abstract class RatingState {}
class RatingInitial extends RatingState {}
class RatingLoading extends RatingState {}
class RatingSuccess extends RatingState {}
class RatingLoaded extends RatingState {
  final double rating;
  final int count;
  final double? myRating;
  RatingLoaded({
    required this.rating,
    required this.count,
    this.myRating,
  });
}
class RatingError extends RatingState {
  final String message;
  RatingError(this.message);
}

class RatingCubit extends Cubit<RatingState> {
  RatingCubit() : super(RatingInitial());

  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  // جيب تقييم الدكتور
  Future<void> getDoctorRating(String doctorId) async {
    try {
      final uid = _auth.currentUser?.uid;

      // جيب تقييمي للدكتور ده
      double? myRating;
      if (uid != null) {
        final myRatingDoc = await _db
            .collection('ratings')
            .doc('${doctorId}_$uid')
            .get();
        if (myRatingDoc.exists) {
          myRating = (myRatingDoc.data()?['rating'] ?? 0).toDouble();
        }
      }

      // جيب الـ average من الـ doctor document
      final doctorDoc = await _db
          .collection('users').doc(doctorId).get();
      final rating =
      (doctorDoc.data()?['rating'] ?? 0).toDouble();
      final count = doctorDoc.data()?['ratingCount'] ?? 0;

      emit(RatingLoaded(
        rating: rating,
        count: count,
        myRating: myRating,
      ));
    } catch (e) {
      emit(RatingError(e.toString()));
    }
  }

  // إضافة/تعديل تقييم
  Future<void> rateDoctor({
    required String doctorId,
    required double rating,
    String? appointmentId,
  }) async {
    emit(RatingLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final ratingDocId = '${doctorId}_$uid';

      // جيب التقييم القديم لو موجود
      final oldDoc = await _db
          .collection('ratings')
          .doc(ratingDocId)
          .get();

      // حفظ التقييم الجديد
      await _db.collection('ratings').doc(ratingDocId).set({
        'doctorId': doctorId,
        'patientId': uid,
        'rating': rating,
        'createdAt': Timestamp.now(),
      });

      // إذا تم التقييم لموعد محدد، يتم تحديث حالة الموعد
      if (appointmentId != null && appointmentId.isNotEmpty) {
        await _db.collection('appointments').doc(appointmentId).update({
          'isRated': true,
        });
      }

      // تحديث الـ average في الـ doctor document
      final doctorDoc = await _db
          .collection('users').doc(doctorId).get();
      final currentRating =
      (doctorDoc.data()?['rating'] ?? 0).toDouble();
      final currentCount = doctorDoc.data()?['ratingCount'] ?? 0;

      double newAvg;
      int newCount;

      if (oldDoc.exists) {
        // تعديل تقييم موجود
        final oldRating =
        (oldDoc.data()?['rating'] ?? 0).toDouble();
        final totalPoints =
            (currentRating * currentCount) - oldRating + rating;
        newCount = currentCount;
        newAvg = totalPoints / newCount;
      } else {
        // تقييم جديد
        final totalPoints =
            (currentRating * currentCount) + rating;
        newCount = currentCount + 1;
        newAvg = totalPoints / newCount;
      }

      await _db.collection('users').doc(doctorId).update({
        'rating': double.parse(newAvg.toStringAsFixed(1)),
        'ratingCount': newCount,
      });

      emit(RatingSuccess());
      await getDoctorRating(doctorId);
    } catch (e) {
      emit(RatingError(e.toString()));
    }
  }
}