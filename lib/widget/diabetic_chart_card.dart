import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../features/diabetic_chart/model/diabetic_chart_model.dart';
import '../Screens/diabetic_chart/diabetic_chart_screen.dart';
import '../Screens/diabetic_chart/diabetic_report_details_screen.dart';
import '../utils/Colors.dart';

class DiabeticChartCard extends StatelessWidget {
  final DiabeticChartModel chart;
  final bool isDoctorView;
  final VoidCallback? onDelete;

  const DiabeticChartCard({
    super.key,
    required this.chart,
    this.isDoctorView = false,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final formattedDate =
        DateFormat('dd/MM/yyyy - hh:mm a').format(chart.createdAt);

    int totalReadings =
        chart.entries.where((e) => e.capillaryBloodSugar.isNotEmpty).length;
    int hypoCount = 0;
    int hyperCount = 0;

    for (var entry in chart.entries) {
      if (entry.cbsCategory == 'hypo') hypoCount++;
      if (entry.cbsCategory == 'hyper') hyperCount++;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: AppColors.blueColor.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          )
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            Navigator.pushNamed(
              context,
              DiabeticReportDetailsScreen.route,
              arguments: {
                'chart': chart,
                'isDoctorView': isDoctorView,
              },
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header Row
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0B5345).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.monitor_heart,
                        color: Color(0xFF0B5345),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "مخطط السكري (Diabetic Chart)",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Color(0xFF0B5345),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          // Text(
                          //   "EH-NUR-FRM-005 • $formattedDate",
                          //   style: TextStyle(
                          //     color: Colors.grey.shade600,
                          //     fontSize: 11,
                          //   ),
                          //   overflow: TextOverflow.ellipsis,
                          // ),
                        ],
                      ),
                    ),
                    if (!isDoctorView && onDelete != null)
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: Colors.red, size: 20),
                        onPressed: onDelete,
                      ),
                  ],
                ),

                const Divider(height: 16),

                // Doctor / Patient Info
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(Icons.person, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              "المريض: ${chart.patientName}",
                              style: const TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (chart.doctorName.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: Row(
                          children: [
                            const Icon(Icons.medical_services_outlined,
                                size: 14, color: Colors.grey),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                "د. ${chart.doctorName}",
                                style: const TextStyle(
                                    fontSize: 11, color: Colors.grey),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),

                if (chart.diagnosis.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    "التشخيص: ${chart.diagnosis}",
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.black87,
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],

                const SizedBox(height: 8),

                // Smart Badges Summary
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _buildBadge(
                      label: "$totalReadings قراءات مسجلة",
                      color: Colors.blue.shade700,
                      bgColor: Colors.blue.shade50,
                    ),
                    if (hypoCount > 0)
                      _buildBadge(
                        label: "⚠️ $hypoCount انخفاض حاد",
                        color: Colors.red.shade700,
                        bgColor: Colors.red.shade50,
                      ),
                    if (hyperCount > 0)
                      _buildBadge(
                        label: "📈 $hyperCount ارتفاع عالي",
                        color: Colors.orange.shade800,
                        bgColor: Colors.orange.shade50,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBadge({
    required String label,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
