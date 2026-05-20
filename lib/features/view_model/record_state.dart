// records_state.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/record_model.dart';

abstract class RecordsState {}
class RecordsInitial extends RecordsState {}
class RecordsLoading extends RecordsState {}
class RecordsSuccess extends RecordsState {
  final List<RecordModel> records;
  RecordsSuccess(this.records);
}
class RecordsError extends RecordsState {
  final String message;
  RecordsError(this.message);
}

// records_cubit.dart
class RecordsCubit extends Cubit<RecordsState> {
  RecordsCubit() : super(RecordsInitial());

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  // جيب records المريض
  void getPatientRecords() async {
    emit(RecordsLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final result = await _firestore
          .collection('records')
          .where('patientId', isEqualTo: uid)
          .where('status', isEqualTo: 'accepted')
          .orderBy('date', descending: true)
          .get();

      final records = result.docs
          .map((doc) => RecordModel.fromJson(doc.data(), doc.id))
          .toList();
      emit(RecordsSuccess(records));
    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }

  // Pending Records للمريض يوافق
  void getPendingRecords() async {
    emit(RecordsLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final result = await _firestore
          .collection('records')
          .where('patientId', isEqualTo: uid)
          .where('status', isEqualTo: 'pending')
          .get();

      final records = result.docs
          .map((doc) => RecordModel.fromJson(doc.data(), doc.id))
          .toList();
      emit(RecordsSuccess(records));
    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }

  // قبول الروشتة
  void acceptRecord(String recordId) async {
    try {
      await _firestore
          .collection('records')
          .doc(recordId)
          .update({'status': 'accepted'});
    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }

  // رفض الروشتة
  void rejectRecord(String recordId) async {
    try {
      await _firestore
          .collection('records')
          .doc(recordId)
          .update({'status': 'rejected'});
    } catch (e) {
      emit(RecordsError(e.toString()));
    }
  }
}