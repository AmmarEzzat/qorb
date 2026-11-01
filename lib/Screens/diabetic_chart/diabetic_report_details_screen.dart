import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../features/diabetic_chart/model/diabetic_chart_model.dart';
import '../../features/diabetic_chart/view_model/diabetic_chart_cubit.dart';
import 'diabetic_chart_screen.dart';

import '../../utils/app_spacing.dart';

class DiabeticReportDetailsScreen extends StatefulWidget {
  static const String route = "DiabeticReportDetailsScreen";

  const DiabeticReportDetailsScreen({super.key});

  @override
  State<DiabeticReportDetailsScreen> createState() =>
      _DiabeticReportDetailsScreenState();
}

class _DiabeticReportDetailsScreenState
    extends State<DiabeticReportDetailsScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'DiabeticReportDetailsScreen',
      screenClass: 'DiabeticReportDetailsScreen',
    );
  }

  bool _initialized = false;
  bool _isEnglish = false;
  DiabeticChartModel? _chart;
  bool _isDoctorView = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map<String, dynamic>) {
        _chart = args['chart'] as DiabeticChartModel?;
        _isDoctorView = args['isDoctorView'] ?? false;
      } else if (args is DiabeticChartModel) {
        _chart = args;
      }
    }
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_isEnglish ? "Confirm Deletion" : "تأكيد الحذف"),
        content: Text(_isEnglish
            ? "Are you sure you want to remove this report from your record?"
            : "هل أنت متأكد من حذف هذا التقرير من سجلك الشخصي؟"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_isEnglish ? "Cancel" : "إلغاء"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              if (_chart != null) {
                if (_isDoctorView) {
                  context
                      .read<DiabeticChartCubit>()
                      .deleteDoctorChart(_chart!.id);
                } else {
                  context
                      .read<DiabeticChartCubit>()
                      .deletePatientChart(_chart!.id);
                }
              }
              Navigator.pop(context);
            },
            child: Text(
              _isEnglish ? "Delete" : "حذف",
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_chart == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("تقرير السكري")),
        body: const Center(child: Text("تعذر تحميل التقرير")),
      );
    }

    final chart = _chart!;
    final formattedDate =
        DateFormat('yyyy/MM/dd - hh:mm a').format(chart.createdAt);
    final doctorTitle = chart.doctorName.isNotEmpty
        ? "عيادة د. ${chart.doctorName}"
        : "العيادة الطبية";

    return Directionality(
      textDirection: _isEnglish ? TextDirection.ltr : TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6F6),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0B5345),
          elevation: 2,
          iconTheme: const IconThemeData(color: Colors.white),
          title: Text(
            _isEnglish ? "Diabetic Report Document" : "التقرير الطبي للسكري",
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
          ),
          centerTitle: true,
          actions: [
            TextButton.icon(
              onPressed: () => setState(() => _isEnglish = !_isEnglish),
              icon: const Icon(Icons.language, color: Colors.white, size: 18),
              label: Text(
                _isEnglish ? "العربية" : "English",
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Report Document Container
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF0B5345), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                doctorTitle,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0B5345),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (chart.doctorSpecialization.isNotEmpty)
                                Text(
                                  chart.doctorSpecialization,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              const SizedBox(height: 2),
                              // const Text(
                              //   "EH-NUR-FRM-005",
                              //   style: TextStyle(
                              //     fontSize: 10,
                              //     fontWeight: FontWeight.bold,
                              //     color: Colors.grey,
                              //   ),
                              // ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            // Container(
                            //   padding: const EdgeInsets.symmetric(
                            //       horizontal: 10, vertical: 4),
                            //   decoration: BoxDecoration(
                            //     color: const Color(0xFFE8F8F5),
                            //     borderRadius: BorderRadius.circular(6),
                            //     border:
                            //         Border.all(color: const Color(0xFF117A65)),
                            //   ),
                            //   // child: Text(
                            //   //   _isEnglish ? "Official Report" : "تقرير رسمي معتمد",
                            //   //   style: const TextStyle(
                            //   //     fontSize: 11,
                            //   //     fontWeight: FontWeight.bold,
                            //   //     color: Color(0xFF0B5345),
                            //   //   ),
                            //   // ),
                            // ),
                            const SizedBox(height: 4),
                            Text(
                              formattedDate,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const Divider(height: 24, thickness: 1.5, color: Color(0xFF0B5345)),

                    // Patient Label Box
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFECF0F1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFF7F8C8D)),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "${_isEnglish ? "Patient Name" : "اسم المريض"}: ${chart.patientName}",
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2C3E50),
                                ),
                              ),
                              // if (chart.mrn.isNotEmpty)
                              //   Text(
                              //     "MRN: ${chart.mrn}",
                              //     style: const TextStyle(
                              //       fontSize: 12,
                              //       fontWeight: FontWeight.w600,
                              //       color: Color(0xFF2C3E50),
                              //     ),
                              //   ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    AppSpacing.hMD,

                    // Diagnosis if present
                    if (chart.diagnosis.isNotEmpty) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF9E7),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFF1C40F)),
                        ),
                        child: Text(
                          "${_isEnglish ? "Diagnosis" : "التشخيص الطبي"}: ${chart.diagnosis}",
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF7D6608),
                          ),
                        ),
                      ),
                      AppSpacing.hMD,
                    ],

                    // Read-Only Table
                    _buildReportTable(chart.entries),

                    AppSpacing.hLG,

                    // Footer Certification
                    Center(
                      child: Column(
                        children: [
                          const Divider(),
                          Text(
                            _isEnglish
                                ? "Certified Diabetic Chart Report - Qorb Medical System"
                                : "نموذج تقرير السكري المعتمد - نظام قرب الطبي",
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0B5345),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              AppSpacing.hLG,

              // Action Buttons
              Row(
                children: [
                  if (_isDoctorView) ...[
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0B5345),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pushNamed(
                            context,
                            DiabeticChartScreen.route,
                            arguments: chart,
                          );
                        },
                        icon: const Icon(Icons.edit, size: 18),
                        label: Text(_isEnglish ? "Edit Chart" : "تعديل التقرير"),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  if (!_isDoctorView) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red, width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: _confirmDelete,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: Text(
                          _isEnglish ? "Remove Report" : "حذف التقرير من سجلي",
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportTable(List<DiabeticChartEntry> entries) {
    if (entries.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text("لا توجد قراءات مسجلة في هذا التقرير",
              style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade400),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Table(
          defaultColumnWidth: const FixedColumnWidth(120),
          border: TableBorder.all(color: Colors.grey.shade300, width: 1),
          children: [
            // Table Header
            TableRow(
              decoration: const BoxDecoration(color: Color(0xFFEAEDED)),
              children: [
                _cell("Date\n(التاريخ)", isHeader: true),
                _cell("Time\n(الوقت)", isHeader: true),
                _cell("Blood Sugar\n(السكر الشعري)", isHeader: true),
                _cell("Uri. Glucose\n(جلوكوز البول)", isHeader: true),
                _cell("Uri. Ketone\n(كيتون البول)", isHeader: true),
                _cell("Insulin\n(إنسولين)", isHeader: true),
                _cell("Oral Meds\n(أدوية فموية)", isHeader: true),
                _cell("Remarks\n(ملاحظات)", isHeader: true),
                _cell("Signature\n(التوقيع)", isHeader: true),
              ],
            ),

            // Table Rows
            ...entries.map((e) {
              final cbsVal = e.capillaryBloodSugar;
              return TableRow(
                children: [
                  _cell(e.date.isNotEmpty ? e.date : "-"),
                  _cell(e.time.isNotEmpty ? e.time : "-"),
                  _cbsCell(cbsVal, e.cbsCategory),
                  _cell(e.urinalysisGlucose.isNotEmpty ? e.urinalysisGlucose : "-"),
                  _cell(e.urinalysisKetone.isNotEmpty ? e.urinalysisKetone : "-"),
                  _cell(e.insulin.isNotEmpty ? e.insulin : "-"),
                  _cell(e.oralHypoglycemic.isNotEmpty ? e.oralHypoglycemic : "-"),
                  _cell(e.remarks.isNotEmpty ? e.remarks : "-"),
                  _cell(e.nurseSignature.isNotEmpty ? e.nurseSignature : "-"),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _cell(String text, {bool isHeader = false}) {
    return Container(
      padding: const EdgeInsets.all(8),
      alignment: Alignment.center,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: isHeader ? 10 : 11,
          fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
          color: isHeader ? const Color(0xFF0B5345) : Colors.black87,
        ),
      ),
    );
  }

  Widget _cbsCell(String val, String category) {
    if (val.isEmpty) return _cell("-");

    Color bg;
    Color fg;
    String badge;

    switch (category) {
      case 'hypo':
        bg = Colors.red.shade50;
        fg = Colors.red.shade800;
        badge = "منخفض ⚠️";
        break;
      case 'normal':
        bg = Colors.green.shade50;
        fg = Colors.green.shade800;
        badge = "طبيعي ✅";
        break;
      case 'elevated':
        bg = Colors.yellow.shade100;
        fg = Colors.orange.shade900;
        badge = "مرتفع ⚠️";
        break;
      case 'hyper':
        bg = Colors.red.shade100;
        fg = Colors.red.shade900;
        badge = "عالي جداً 🚨";
        break;
      default:
        bg = Colors.grey.shade100;
        fg = Colors.black87;
        badge = "";
    }

    return Container(
      padding: const EdgeInsets.all(6),
      color: bg,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            "$val mg/dL",
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg),
          ),
          if (badge.isNotEmpty)
            Text(badge, style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: fg)),
        ],
      ),
    );
  }
}
