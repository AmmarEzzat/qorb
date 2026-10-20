import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../features/diabetic_chart/model/diabetic_chart_model.dart';
import '../features/diabetic_chart/view_model/diabetic_chart_cubit.dart';
import 'diabetic_chart_card.dart';

class DiabeticChartsListSheet extends StatelessWidget {
  final List<DiabeticChartModel> charts;
  final bool isDoctorView;

  const DiabeticChartsListSheet({
    super.key,
    required this.charts,
    this.isDoctorView = false,
  });

  static void show(
    BuildContext context, {
    required List<DiabeticChartModel> charts,
    required bool isDoctorView,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DiabeticChartsListSheet(
        charts: charts,
        isDoctorView: isDoctorView,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Ensure charts are sorted by createdAt descending
    final sortedCharts = List<DiabeticChartModel>.from(charts)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: const BoxDecoration(
        color: Color(0xFFF9F9F9),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade400,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.history_edu, color: Color(0xFF0B5345), size: 24),
                  const SizedBox(width: 8),
                  Text(
                    "مخططات السكري السابقة (${sortedCharts.length})",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Color(0xFF0B5345),
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.grey),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),

          const Divider(height: 16),

          // Charts List
          Flexible(
            child: sortedCharts.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text(
                        "لا توجد مخططات سكري سابقة",
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: sortedCharts.length,
                    itemBuilder: (context, index) {
                      final chart = sortedCharts[index];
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
                                    : "هل تريد حذف هذا المخطط من سجلك الشخصي؟",
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text("إلغاء"),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red),
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    if (isDoctorView) {
                                      context
                                          .read<DiabeticChartCubit>()
                                          .deleteDoctorChart(chart.id);
                                    } else {
                                      context
                                          .read<DiabeticChartCubit>()
                                          .deletePatientChart(chart.id);
                                    }
                                  },
                                  child: const Text("حذف",
                                      style: TextStyle(color: Colors.white)),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
