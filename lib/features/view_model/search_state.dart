// search_state.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/user_model.dart';

abstract class SearchState {}

class SearchInitial extends SearchState {}

class SearchLoading extends SearchState {}

class SearchSuccess extends SearchState {
  final List<UserModel> patients;

  SearchSuccess(this.patients);
}

class SearchEmpty extends SearchState {}

class SearchError extends SearchState {
  final String message;

  SearchError(this.message);
}
// search_cubit.dart
class SearchCubit extends Cubit<SearchState> {
  SearchCubit() : super(SearchInitial());

  final _firestore = FirebaseFirestore.instance;

  void searchPatient(String username) async {
    if (username.isEmpty) {
      emit(SearchInitial());
      return;
    }
    emit(SearchLoading());
    try {
      final result = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'patient')
          .where('username', isEqualTo: username)
          .get();

      if (result.docs.isEmpty) {
        emit(SearchEmpty());
      } else {
        final patients = result.docs
            .map((doc) => UserModel.fromJson(doc.data(), doc.id))
            .toList();
        emit(SearchSuccess(patients));
      }
    } catch (e) {
      emit(SearchError(e.toString()));
    }
  }
}