import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'search_state.dart';


class SearchCubit extends Cubit<SearchState> {
  SearchCubit() : super(SearchInitial());

  final _firestore = FirebaseFirestore.instance;

  void searchPatient(String query) async {
    if (query.isEmpty) {
      emit(SearchInitial());
      return;
    }
    if (query.length < 2) return; // ← انتظر على الأقل حرفين

    emit(SearchLoading());
    try {
      final result = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'patient')
          .get();

      // ← Filter محلي أسهل وأشغال
      final patients = result.docs
          .map((doc) => UserModel.fromJson(doc.data(), doc.id))
          .where((user) =>
      (user.username ?? '').toLowerCase()
          .contains(query.toLowerCase()) ||
          (user.name ?? '').toLowerCase()
              .contains(query.toLowerCase()))
          .toList();

      if (patients.isEmpty) {
        emit(SearchEmpty());
      } else {
        emit(SearchSuccess(patients));
      }
    } catch (e) {
      emit(SearchError(e.toString()));
    }
  }
  void searchDoctor(String query) async {
    if (query.isEmpty) {
      emit(SearchInitial());
      return;
    }
    emit(SearchLoading());
    try {
      final result = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'doctor')
          .get();

      final doctors = result.docs
          .map((doc) => UserModel.fromJson(doc.data(), doc.id))
          .where((user) =>
      (user.name ?? '').toLowerCase()
          .contains(query.toLowerCase()) ||
          (user.specialization ?? '').toLowerCase()
              .contains(query.toLowerCase()))
          .toList();

      if (doctors.isEmpty) {
        emit(SearchEmpty());
      } else {
        emit(SearchSuccess(doctors));
      }
    } catch (e) {
      emit(SearchError(e.toString()));
    }
  }
}