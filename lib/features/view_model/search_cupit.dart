import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'search_state.dart';

class SearchCubit extends Cubit<SearchState> {
  SearchCubit() : super(SearchInitial());

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> searchPatient(String query) async {
    if (query.trim().isEmpty) {
      emit(SearchInitial());
      return;
    }

    if (query.trim().length < 2) {
      return;
    }

    emit(SearchLoading());

    try {
      final result = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'patient')
          .get();

      final searchQuery = query.trim().toLowerCase();

      final List<UserModel> patients = result.docs
          .map(
            (doc) => UserModel.fromJson(
          doc.data(),
          doc.id,
        ),
      )
          .where(
            (user) =>
        (user.username ?? '').toLowerCase().contains(searchQuery) ||
            (user.name ?? '').toLowerCase().contains(searchQuery),
      )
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

  Future<void> searchDoctor(String query) async {
    if (query.trim().isEmpty) {
      emit(SearchInitial());
      return;
    }

    emit(SearchLoading());

    try {
      final result = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'doctor')
          .get();

      final searchQuery = query.trim().toLowerCase();

      final List<UserModel> doctors = result.docs
          .map(
            (doc) => UserModel.fromJson(
          doc.data(),
          doc.id,
        ),
      )
          .where((user) {
        // دكاترة المؤسسة فقط (listedInDoctorSearch == false أو عنده organizationId) مش في البحث العادي
        if (user.listedInDoctorSearch == false || user.organizationId != null) {
          return false;
        }
        return (user.name ?? '').toLowerCase().contains(searchQuery) ||
            (user.specialization ?? '').toLowerCase().contains(searchQuery);
      }).toList();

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