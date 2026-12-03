import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../model/diabetic_chart_model.dart';

abstract class DiabeticChartState {}

class DiabeticChartInitial extends DiabeticChartState {}

class DiabeticChartLoading extends DiabeticChartState {}

class DiabeticChartsLoaded extends DiabeticChartState {
  final List<DiabeticChartModel> charts;
  DiabeticChartsLoaded(this.charts);
}

class DiabeticChartSaved extends DiabeticChartState {
  final String chartId;
  DiabeticChartSaved(this.chartId);
}

class DiabeticChartError extends DiabeticChartState {
  final String message;
  DiabeticChartError(this.message);
}

class DiabeticChartCubit extends Cubit<DiabeticChartState> {
  DiabeticChartCubit() : super(DiabeticChartInitial());

  final _firestore = FirebaseFirestore.instance;
  StreamSubscription? _subscription;

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }

  // Save or Update Diabetic Chart
  Future<void> saveChart(DiabeticChartModel chart) async {
    emit(DiabeticChartLoading());
    try {
      if (chart.id.isNotEmpty) {
        await _firestore
            .collection('diabetic_charts')
            .doc(chart.id)
            .set(chart.toJson(), SetOptions(merge: true));
        emit(DiabeticChartSaved(chart.id));
      } else {
        final docRef = await _firestore
            .collection('diabetic_charts')
            .add(chart.toJson());
        emit(DiabeticChartSaved(docRef.id));
      }
    } catch (e) {
      emit(DiabeticChartError("فشل حفظ مخطط السكري: ${e.toString()}"));
    }
  }

  // Stream patient's diabetic charts (filtered by deletedByPatient)
  void getPatientCharts(String patientId) {
    emit(DiabeticChartLoading());
    _subscription?.cancel();
    try {
      _subscription = _firestore
          .collection('diabetic_charts')
          .where('patientId', isEqualTo: patientId)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .listen(
        (snapshot) {
          final charts = snapshot.docs
              .map((doc) => DiabeticChartModel.fromJson(doc.data(), doc.id))
              .where((c) => c.deletedByPatient == false)
              .toList();
          emit(DiabeticChartsLoaded(charts));
        },
        onError: (error) {
          emit(DiabeticChartError("تعذر جلب مخططات السكري: $error"));
        },
      );
    } catch (e) {
      emit(DiabeticChartError(e.toString()));
    }
  }

  // Stream doctor's created charts (filtered by deletedByDoctor)
  void getDoctorCharts(String doctorId) {
    emit(DiabeticChartLoading());
    _subscription?.cancel();
    try {
      _subscription = _firestore
          .collection('diabetic_charts')
          .where('doctorId', isEqualTo: doctorId)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .listen(
        (snapshot) {
          final charts = snapshot.docs
              .map((doc) => DiabeticChartModel.fromJson(doc.data(), doc.id))
              .where((c) => c.deletedByDoctor == false)
              .toList();
          emit(DiabeticChartsLoaded(charts));
        },
        onError: (error) {
          emit(DiabeticChartError("تعذر جلب المخططات: $error"));
        },
      );
    } catch (e) {
      emit(DiabeticChartError(e.toString()));
    }
  }

  // Delete by Patient (Independent)
  Future<void> deletePatientChart(String chartId) async {
    try {
      await _firestore.collection('diabetic_charts').doc(chartId).update({
        'deletedByPatient': true,
      });
    } catch (e) {
      emit(DiabeticChartError("فشل حذف المخطط: $e"));
    }
  }

  // Delete by Doctor (Independent)
  Future<void> deleteDoctorChart(String chartId) async {
    try {
      await _firestore.collection('diabetic_charts').doc(chartId).update({
        'deletedByDoctor': true,
      });
    } catch (e) {
      emit(DiabeticChartError("فشل حذف المخطط: $e"));
    }
  }

  // Hard Delete
  Future<void> deleteChart(String chartId) async {
    try {
      await _firestore.collection('diabetic_charts').doc(chartId).delete();
    } catch (e) {
      emit(DiabeticChartError("فشل حذف المخطط: $e"));
    }
  }
}
