// // prescription_state.dart
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
//
// abstract class PrescriptionState {}
// class PrescriptionInitial extends PrescriptionState {}
// class PrescriptionLoading extends PrescriptionState {}
// class PrescriptionSuccess extends PrescriptionState {}
// class PrescriptionError extends PrescriptionState {
//   final String message;
//   PrescriptionError(this.message);
// }
//
// // prescription_cubit.dart
// class PrescriptionCubit extends Cubit<PrescriptionState> {
//   PrescriptionCubit() : super(PrescriptionInitial());
//
//   final _firestore = FirebaseFirestore.instance;
//   final _auth = FirebaseAuth.instance;
//
//
//
//   void savePrescription({
//     required String patientId,
//     required String patientName,
//     required String doctorName,
//     required String doctorSpecialization,
//     required String diagnosis,
//     required List<Map<String, dynamic>> medicines,
//     String? notes,
//   }) async {
//     emit(PrescriptionLoading());
//     try {
//       await _firestore.collection('records').add({
//         'patientId': patientId,
//         'patientName': patientName,
//         'doctorId': _auth.currentUser!.uid,
//         'doctorName': doctorName,
//         'doctorSpecialization': doctorSpecialization,
//         'diagnosis': diagnosis,
//         'medicines': medicines,
//         'notes': notes ?? '',
//         'status': 'pending',
//         'date': Timestamp.now(),
//       });
//       emit(PrescriptionSuccess());
//     } catch (e) {
//       emit(PrescriptionError(e.toString()));
//     }
//   }
//
// }