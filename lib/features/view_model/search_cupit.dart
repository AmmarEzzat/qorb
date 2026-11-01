import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'search_state.dart';

class SearchCubit extends Cubit<SearchState> {
  SearchCubit() : super(SearchInitial());

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String _normalizeText(String text) {
    return text
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[أإآ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll(RegExp(r'[\u064B-\u0652]'), '');
  }

  Future<void> searchPatient(String query) async {
    final cleanQuery = _normalizeText(query);
    if (cleanQuery.isEmpty) {
      emit(SearchInitial());
      return;
    }

    emit(SearchLoading());

    try {
      // جلب المرضى بحجم أوسع حتى لا يتم استبعاد مرضى لمجرد ترتيب إنشائهم
      final resultLower = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'patient')
          .limit(100)
          .get();

      var docs = resultLower.docs;

      if (docs.isEmpty) {
        final resultUpper = await _firestore
            .collection('users')
            .where('role', isEqualTo: 'Patient')
            .limit(100)
            .get();
        docs = resultUpper.docs;
      }

      final List<UserModel> patients = docs
          .map((doc) => UserModel.fromJson(doc.data(), doc.id))
          .where((user) {
            final name = _normalizeText(user.name ?? '');
            final username = _normalizeText(user.username ?? '');
            final phone = (user.phone ?? '').trim();
            final email = (user.email ?? '').toLowerCase().trim();

            return name.contains(cleanQuery) ||
                username.contains(cleanQuery) ||
                phone.contains(cleanQuery) ||
                email.contains(cleanQuery);
          })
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
    final cleanQuery = _normalizeText(query);
    if (cleanQuery.isEmpty) {
      emit(SearchInitial());
      return;
    }

    emit(SearchLoading());

    try {
      final resultLower = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'doctor')
          .limit(100)
          .get();

      var docs = resultLower.docs;

      if (docs.isEmpty) {
        final resultUpper = await _firestore
            .collection('users')
            .where('role', isEqualTo: 'Doctor')
            .limit(100)
            .get();
        docs = resultUpper.docs;
      }

      final List<UserModel> doctors = docs
          .map((doc) => UserModel.fromJson(doc.data(), doc.id))
          .where((user) {
            if (user.listedInDoctorSearch == false || user.organizationId != null) {
              return false;
            }
            final name = _normalizeText(user.name ?? '');
            final spec = _normalizeText(user.specialization ?? '');
            final phone = (user.phone ?? '').trim();

            return name.contains(cleanQuery) ||
                spec.contains(cleanQuery) ||
                phone.contains(cleanQuery);
          })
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