// lib/features/family/view_model/family_cubit.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/family_member_model.dart';


abstract class FamilyState {}
class FamilyInitial extends FamilyState {}
class FamilyLoading extends FamilyState {}
class FamilySuccess extends FamilyState {
  final List<FamilyMemberModel> members;
  FamilySuccess(this.members);
}
class FamilyMemberAdded extends FamilyState {}
class FamilyMemberDeleted extends FamilyState {}
class FamilyError extends FamilyState {
  final String message;
  FamilyError(this.message);
}

class FamilyCubit extends Cubit<FamilyState> {
  FamilyCubit() : super(FamilyInitial());

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  // جيب أفراد الأسرة
  void getFamilyMembers() async {
    emit(FamilyLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final result = await _firestore
          .collection('users')
          .doc(uid)
          .collection('family_members')
          .orderBy('name')
          .get();

      final members = result.docs
          .map((doc) => FamilyMemberModel.fromJson(doc.data(), doc.id))
          .toList();
      emit(FamilySuccess(members));
    } catch (e) {
      emit(FamilyError(e.toString()));
    }
  }

  // ضيف فرد
  void addFamilyMember(FamilyMemberModel member) async {
    emit(FamilyLoading());
    try {
      final uid = _auth.currentUser!.uid;
      await _firestore
          .collection('users')
          .doc(uid)
          .collection('family_members')
          .add(member.toJson());
      emit(FamilyMemberAdded());
      getFamilyMembers(); // refresh
    } catch (e) {
      emit(FamilyError(e.toString()));
    }
  }

  // احذف فرد
  void deleteFamilyMember(String memberId) async {
    try {
      final uid = _auth.currentUser!.uid;
      await _firestore
          .collection('users')
          .doc(uid)
          .collection('family_members')
          .doc(memberId)
          .delete();
      getFamilyMembers(); // refresh
    } catch (e) {
      emit(FamilyError(e.toString()));
    }
  }
  void updateFamilyMember(FamilyMemberModel member) async {
    emit(FamilyLoading());
    try {
      final uid = _auth.currentUser!.uid;
      await _firestore
          .collection('users')
          .doc(uid)
          .collection('family_members')
          .doc(member.id)
          .update(member.toJson());
      getFamilyMembers(); // refresh
    } catch (e) {
      emit(FamilyError(e.toString()));
    }
  }
  void getFamilyMembersForPatient(String patientId) async {
    emit(FamilyLoading());
    try {
      final result = await _firestore
          .collection('users')
          .doc(patientId)
          .collection('family_members')
          .orderBy('name')
          .get();

      final members = result.docs
          .map((doc) => FamilyMemberModel.fromJson(doc.data(), doc.id))
          .toList();
      emit(FamilySuccess(members));
    } catch (e) {
      emit(FamilyError(e.toString()));
    }
  }
}