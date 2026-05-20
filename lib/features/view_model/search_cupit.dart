import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'search_state.dart';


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