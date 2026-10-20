import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/diabetic_chart/model/diabetic_chart_model.dart';
import '../../features/diabetic_chart/view_model/diabetic_chart_cubit.dart';
import 'diabetic_chart_screen.dart';
import '../../widget/diabetic_chart_card.dart';
import '../../utils/Colors.dart';
import '../../utils/app_spacing.dart';

class DiabeticChartsScreen extends StatefulWidget {
  static const String route = "DiabeticChartsScreen";

  const DiabeticChartsScreen({super.key});

  @override
  State<DiabeticChartsScreen> createState() => _DiabeticChartsScreenState();
}

class _DiabeticChartsScreenState extends State<DiabeticChartsScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'DiabeticChartsScreen',
      screenClass: 'DiabeticChartsScreen',
    );
  }

  bool _initialized = false;
  String patientId = '';
  String patientName = '';
  bool isDoctorView = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

      if (args is Map<String, dynamic>) {
        patientId = args['patientId'] ?? currentUid;
        patientName = args['patientName'] ?? '';
        isDoctorView = args['isDoctorView'] ?? false;
      } else if (args is String) {
        patientId = args;
        isDoctorView = true;
      } else {
        patientId = currentUid;
        isDoctorView = false;
      }

      context.read<DiabeticChartCubit>().getPatientCharts(patientId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B5345),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 2,
        centerTitle: true,
        title: Column(
          children: [
            const Text(
              "تقارير السكري",
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
            ),
            if (patientName.isNotEmpty)
              Text(
                "المريض: $patientName",
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () {
              context.read<DiabeticChartCubit>().getPatientCharts(patientId);
            },
          ),
        ],
      ),
      body: BlocBuilder<DiabeticChartCubit, DiabeticChartState>(
        builder: (context, state) {
          if (state is DiabeticChartLoading) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF0B5345)),
            );
          }

          if (state is DiabeticChartError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  AppSpacing.hMD,
                  Text(state.message, style: const TextStyle(color: Colors.grey)),
                  AppSpacing.hMD,
                  ElevatedButton(
                    onPressed: () {
                      context.read<DiabeticChartCubit>().getPatientCharts(patientId);
                    },
                    child: const Text("إعادة المحاولة"),
                  ),
                ],
              ),
            );
          }

          if (state is DiabeticChartsLoaded) {
            final charts = state.charts;

            if (charts.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.description_outlined, size: 60, color: Colors.grey.shade300),
                    AppSpacing.hMD,
                    const Text("لا توجد تقارير سكري مسجلة بعد", style: TextStyle(color: Colors.grey)),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: charts.length,
              itemBuilder: (context, index) {
                final chart = charts[index];
                return DiabeticChartCard(
                  chart: chart,
                  isDoctorView: isDoctorView,
                  onDelete: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text("تأكيد الحذف"),
                        content: Text(
                          isDoctorView
                              ? "هل تريد حذف هذا المخطط من سجلك كطبيب؟"
                              : "هل تريد حذف هذا التقرير من سجلك الشخصي؟",
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text("إلغاء"),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                            onPressed: () {
                              Navigator.pop(ctx);
                              if (isDoctorView) {
                                context.read<DiabeticChartCubit>().deleteDoctorChart(chart.id);
                              } else {
                                context.read<DiabeticChartCubit>().deletePatientChart(chart.id);
                              }
                            },
                            child: const Text("حذف", style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          }

          return const SizedBox.shrink();
        },
      ),
      floatingActionButton: isDoctorView
          ? FloatingActionButton.extended(
              backgroundColor: const Color(0xFF0B5345),
              onPressed: () {
                Navigator.pushNamed(
                  context,
                  DiabeticChartScreen.route,
                  arguments: {
                    'patientId': patientId,
                    'patientName': patientName,
                  },
                );
              },
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text("تقرير جديد", style: TextStyle(color: Colors.white)),
            )
          : null,
    );
  }
}
