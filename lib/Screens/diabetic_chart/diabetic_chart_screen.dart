import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' as intl;
import '../../features/diabetic_chart/model/diabetic_chart_model.dart';
import '../../features/diabetic_chart/view_model/diabetic_chart_cubit.dart';
import '../../utils/app_spacing.dart';

class DiabeticChartScreen extends StatefulWidget {
  static const String route = "DiabeticChartScreen";

  const DiabeticChartScreen({super.key});

  @override
  State<DiabeticChartScreen> createState() => _DiabeticChartScreenState();
}

class _DiabeticChartScreenState extends State<DiabeticChartScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'DiabeticChartScreen',
      screenClass: 'DiabeticChartScreen',
    );
  }

  bool _initialized = false;
  bool _isEnglish = false;
  bool _isSaving = false;

  String? chartId;
  String patientId = '';
  String patientName = '';
  String mrn = '';
  String doctorId = '';
  String doctorName = '';
  String assistantId = '';
  String diagnosis = '';

  final TextEditingController _patientNameController = TextEditingController();
  final TextEditingController _mrnController = TextEditingController();
  final TextEditingController _diagnosisController = TextEditingController();

  List<_RowControllers> _rowControllers = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;

      final args = ModalRoute.of(context)?.settings.arguments;

      if (args is DiabeticChartModel) {
        chartId = args.id;
        patientId = args.patientId;
        patientName = args.patientName;
        mrn = args.mrn;
        doctorId = args.doctorId;
        doctorName = args.doctorName;
        assistantId = args.assistantId;
        diagnosis = args.diagnosis;

        _patientNameController.text = patientName;
        _mrnController.text = mrn;
        _diagnosisController.text = diagnosis;

        if (args.entries.isNotEmpty) {
          _rowControllers = args.entries.map((e) => _RowControllers.fromEntry(e)).toList();
        } else {
          _generateDefaultRows(12);
        }
      } else if (args is Map<String, dynamic>) {
        patientId = args['patientId'] ?? '';
        patientName = args['patientName'] ?? '';
        mrn = args['mrn'] ?? patientId.substring(0, patientId.length > 8 ? 8 : patientId.length).toUpperCase();
        doctorId = args['doctorId'] ?? FirebaseAuth.instance.currentUser?.uid ?? '';
        doctorName = args['doctorName'] ?? '';

        _patientNameController.text = patientName;
        _mrnController.text = mrn;

        _generateDefaultRows(12);
        _fetchUserInfo();
      } else {
        _generateDefaultRows(12);
        _fetchUserInfo();
      }
    }
  }

  void _generateDefaultRows(int count) {
    _rowControllers = List.generate(
      count,
      (index) => _RowControllers(),
    );
  }

  Future<void> _fetchUserInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      if (doctorId.isEmpty) doctorId = user.uid;
      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists && mounted) {
          setState(() {
            if (doctorName.isEmpty) {
              doctorName = doc.data()?['name'] ?? user.displayName ?? '';
            }
          });
        }
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _patientNameController.dispose();
    _mrnController.dispose();
    _diagnosisController.dispose();
    for (var rc in _rowControllers) {
      rc.dispose();
    }
    super.dispose();
  }

  void _addNewRow() {
    setState(() {
      final newRow = _RowControllers();
      // Auto fill date & time for new row
      final now = DateTime.now();
      newRow.date.text = intl.DateFormat('yyyy-MM-dd').format(now);
      newRow.time.text = intl.DateFormat('hh:mm a').format(now);
      newRow.nurseSignature.text = doctorName;
      _rowControllers.add(newRow);
    });
  }

  void _resetForm() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_isEnglish ? "Clear Form" : "تصفير النموذج"),
        content: Text(_isEnglish
            ? "Are you sure you want to clear all fields?"
            : "هل أنت متأكد من تفريغ كافة الحقول والبناء من جديد؟"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_isEnglish ? "Cancel" : "إلغاء"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _diagnosisController.clear();
                _rowControllers.clear();
                _generateDefaultRows(12);
              });
            },
            child: Text(_isEnglish ? "Clear" : "تصفير", style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _saveChart() async {
    if (_isSaving) return;

    setState(() => _isSaving = true);

    final entries = _rowControllers.map((rc) => rc.toEntry()).toList();

    final chartModel = DiabeticChartModel(
      id: chartId ?? '',
      patientId: patientId,
      patientName: _patientNameController.text.trim(),
      mrn: _mrnController.text.trim(),
      doctorId: doctorId,
      doctorName: doctorName,
      assistantId: assistantId,
      diagnosis: _diagnosisController.text.trim(),
      createdAt: DateTime.now(),
      entries: entries,
    );

    try {
      await context.read<DiabeticChartCubit>().saveChart(chartModel);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEnglish
                ? "Diabetic chart saved successfully!"
                : "تم حفظ مخطط السكري بنجاح في سجل المريض!"),
            backgroundColor: const Color(0xFF0B5345),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("خطأ أثناء الحفظ: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isEnglish ? TextDirection.ltr : TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF9F9F9),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0B5345),
          elevation: 2,
          iconTheme: const IconThemeData(color: Colors.white),
          title: Text(
            _isEnglish ? "Diabetic Chart (EH-NUR-FRM-005)" : "مخطط السكري (Diabetic Chart)",
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
          ),
          centerTitle: true,
          actions: [
            TextButton.icon(
              onPressed: () => setState(() => _isEnglish = !_isEnglish),
              icon: const Icon(Icons.language, color: Colors.white, size: 18),
              label: Text(
                _isEnglish ? "العربية" : "English",
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Toolbar
              _buildToolbar(),

              AppSpacing.hMD,

              // Form Main Container
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF0B5345), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Hospital Header
                    _buildHeader(),

                    const Divider(height: 24, thickness: 1.5, color: Color(0xFF0B5345)),

                    // Patient Label Box
                    _buildPatientLabelBox(),

                    AppSpacing.hMD,

                    // Diabetic Chart Table
                    _buildTable(),

                    AppSpacing.hLG,

                    // Diagnosis Section
                    _buildDiagnosisSection(),

                    AppSpacing.hLG,

                    // Footer Title & Reference Code
                    _buildFooter(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToolbar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceEvenly,
        spacing: 8,
        runSpacing: 8,
        children: [
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF117A65),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onPressed: _isSaving ? null : _saveChart,
            icon: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.save, size: 18),
            label: Text(_isEnglish ? "Save Record" : "حفظ المخطط"),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0B5345),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            onPressed: _addNewRow,
            icon: const Icon(Icons.add_circle_outline, size: 18),
            label: Text(_isEnglish ? "Add Row" : "إضافة صف جديد"),
          ),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: const BorderSide(color: Colors.red),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            onPressed: _resetForm,
            icon: const Icon(Icons.clear_all, size: 18),
            label: Text(_isEnglish ? "Clear All" : "تصفير"),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final titleAr = doctorName.isNotEmpty ? "عيادة د. $doctorName" : "العيادة الطبية";
    final titleEn = doctorName.isNotEmpty ? "Dr. $doctorName Clinic" : "Medical Clinic";

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isEnglish ? titleEn : titleAr,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0B5345),
                ),
                overflow: TextOverflow.ellipsis,
              ),
              const Text(
                "EH-NUR-FRM-005",
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _isEnglish ? "Diabetic Chart" : "مخطط السكري",
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFFC0392B),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F8F5),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0xFF117A65)),
              ),
              child: Text(
                _isEnglish ? "Certified Form" : "نموذج معتمد",
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0B5345),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPatientLabelBox() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFECF0F1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFF7F8C8D), style: BorderStyle.solid, width: 1.5),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          const Text(
            "LABEL",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 4,
              color: Color(0xFF2C3E50),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _patientNameController,
                  keyboardType: TextInputType.name,
                  decoration: InputDecoration(
                    labelText: _isEnglish ? "Patient Name" : "اسم المريض",
                    isDense: true,
                    filled: true,
                    fillColor: Colors.white,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _mrnController,
                  keyboardType: TextInputType.text,
                  decoration: InputDecoration(
                    labelText: _isEnglish ? "MRN" : "الرقم الطبي (MRN)",
                    isDense: true,
                    filled: true,
                    fillColor: Colors.white,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTable() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFF333333)),
        ),
        child: Table(
          defaultColumnWidth: const FixedColumnWidth(130),
          border: TableBorder.all(color: Colors.grey.shade400, width: 1),
          children: [
            // Header Row 1
            TableRow(
              decoration: const BoxDecoration(color: Color(0xFFEAEDED)),
              children: [
                _tableHeaderCell(_isEnglish ? "Date\n(التاريخ)" : "Date\n(التاريخ)", height: 50),
                _tableHeaderCell(_isEnglish ? "Time\n(الوقت)" : "Time\n(الوقت)", height: 50),
                _tableHeaderCell(_isEnglish ? "Capillary Blood Sugar\n(سكر الدم الشعري)" : "Capillary Blood Sugar\n(سكر الدم الشعري)", height: 50),
                _tableHeaderCell(_isEnglish ? "Urinalysis Glucose\n(جلوكوز البول)" : "Urinalysis Glucose\n(جلوكوز البول)", height: 50),
                _tableHeaderCell(_isEnglish ? "Urinalysis Ketone\n(كيتون البول)" : "Urinalysis Ketone\n(كيتون البول)", height: 50),
                _tableHeaderCell(_isEnglish ? "Insulin\n(إنسولين)" : "Insulin\n(إنسولين)", height: 50),
                _tableHeaderCell(_isEnglish ? "Oral Hypoglycemic\n(أدوية السكر الفموية)" : "Oral Hypoglycemic\n(أدوية السكر الفموية)", height: 50),
                _tableHeaderCell(_isEnglish ? "Remarks\n(ملاحظات)" : "Remarks\n(ملاحظات)", height: 50),
                _tableHeaderCell(_isEnglish ? "Nurse/Doctor Sig.\n(التوقيع والرقم)" : "Nurse/Doctor Sig.\n(التوقيع والرقم)", height: 50),
                _tableHeaderCell(_isEnglish ? "Action" : "حذف", height: 50),
              ],
            ),

            // Data Rows
            ..._rowControllers.asMap().entries.map((entry) {
              final idx = entry.key;
              final rc = entry.value;
              return _buildDataRow(idx, rc);
            }),
          ],
        ),
      ),
    );
  }

  Widget _tableHeaderCell(String text, {double height = 40}) {
    return Container(
      height: height,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(4),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: Colors.black87),
      ),
    );
  }

  TableRow _buildDataRow(int index, _RowControllers rc) {
    return TableRow(
      children: [
        // Date cell
        Padding(
          padding: const EdgeInsets.all(2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: rc.date,
                style: const TextStyle(fontSize: 11),
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.all(6),
                  border: OutlineInputBorder(),
                ),
              ),
              InkWell(
                onTap: () {
                  final now = DateTime.now();
                  rc.date.text = intl.DateFormat('yyyy-MM-dd').format(now);
                },
                child: Text(
                  _isEnglish ? "Today" : "اليوم",
                  style: const TextStyle(fontSize: 9, color: Color(0xFF117A65), fontWeight: FontWeight.bold),
                ),
              )
            ],
          ),
        ),

        // Time cell
        Padding(
          padding: const EdgeInsets.all(2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: rc.time,
                style: const TextStyle(fontSize: 11),
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.all(6),
                  border: OutlineInputBorder(),
                ),
              ),
              InkWell(
                onTap: () {
                  final now = DateTime.now();
                  rc.time.text = intl.DateFormat('hh:mm a').format(now);
                },
                child: Text(
                  _isEnglish ? "Now" : "الآن",
                  style: const TextStyle(fontSize: 9, color: Color(0xFF117A65), fontWeight: FontWeight.bold),
                ),
              )
            ],
          ),
        ),

        // Capillary Blood Sugar Cell (Smart Alerting)
        Padding(
          padding: const EdgeInsets.all(2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: rc.cbs,
                keyboardType: TextInputType.number,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: "mg/dL",
                  contentPadding: const EdgeInsets.all(6),
                  border: const OutlineInputBorder(),
                  fillColor: _getCbsBgColor(rc.cbs.text),
                  filled: true,
                ),
              ),
              if (rc.cbs.text.isNotEmpty) _getCbsBadge(rc.cbs.text),
            ],
          ),
        ),

        // Urinalysis Glucose
        Padding(
          padding: const EdgeInsets.all(2),
          child: TextField(
            controller: rc.uriGlu,
            style: const TextStyle(fontSize: 11),
            decoration: const InputDecoration(
              isDense: true,
              hintText: "Neg / + / ++",
              contentPadding: EdgeInsets.all(6),
              border: OutlineInputBorder(),
            ),
          ),
        ),

        // Urinalysis Ketone
        Padding(
          padding: const EdgeInsets.all(2),
          child: TextField(
            controller: rc.uriKet,
            style: const TextStyle(fontSize: 11),
            decoration: const InputDecoration(
              isDense: true,
              hintText: "Neg / Trace / +",
              contentPadding: EdgeInsets.all(6),
              border: OutlineInputBorder(),
            ),
          ),
        ),

        // Insulin
        Padding(
          padding: const EdgeInsets.all(2),
          child: TextField(
            controller: rc.insulin,
            style: const TextStyle(fontSize: 11),
            decoration: const InputDecoration(
              isDense: true,
              hintText: "IU",
              contentPadding: EdgeInsets.all(6),
              border: OutlineInputBorder(),
            ),
          ),
        ),

        // Oral Hypoglycemic
        Padding(
          padding: const EdgeInsets.all(2),
          child: TextField(
            controller: rc.oral,
            style: const TextStyle(fontSize: 11),
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.all(6),
              border: OutlineInputBorder(),
            ),
          ),
        ),

        // Remarks + Smart Suggestions
        Padding(
          padding: const EdgeInsets.all(2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: rc.remarks,
                style: const TextStyle(fontSize: 11),
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.all(6),
                  border: OutlineInputBorder(),
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.quickreply, size: 14, color: Color(0xFF117A65)),
                tooltip: "ملاحظات سريعة",
                onSelected: (val) {
                  rc.remarks.text = val;
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(value: "صائم", child: Text("صائم (Fasting)")),
                  const PopupMenuItem(value: "قبل الأكل", child: Text("قبل الأكل (Preprandial)")),
                  const PopupMenuItem(value: "بعد الأكل بساعتين", child: Text("بعد الأكل بساعتين (2h Post)")),
                  const PopupMenuItem(value: "جرعة تصحيحية", child: Text("جرعة تصحيحية (Correction)")),
                  const PopupMenuItem(value: "قبل النوم", child: Text("قبل النوم (Bedtime)")),
                ],
              )
            ],
          ),
        ),

        // Nurse / Doctor Signature
        Padding(
          padding: const EdgeInsets.all(2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: rc.nurseSignature,
                style: const TextStyle(fontSize: 11),
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.all(6),
                  border: OutlineInputBorder(),
                ),
              ),
              InkWell(
                onTap: () {
                  rc.nurseSignature.text = doctorName.isNotEmpty ? doctorName : "Dr/Nurse";
                },
                child: Text(
                  _isEnglish ? "Auto Signature" : "توقيع تلقائي",
                  style: const TextStyle(fontSize: 8, color: Color(0xFF117A65), fontWeight: FontWeight.bold),
                ),
              )
            ],
          ),
        ),

        // Delete Row
        Center(
          child: IconButton(
            icon: const Icon(Icons.remove_circle, color: Colors.red, size: 18),
            onPressed: () {
              setState(() {
                _rowControllers.removeAt(index);
              });
            },
          ),
        ),
      ],
    );
  }

  Color _getCbsBgColor(String text) {
    final val = double.tryParse(text.trim());
    if (val == null) return Colors.white;
    if (val < 70) return Colors.red.shade50;
    if (val <= 140) return Colors.green.shade50;
    if (val <= 200) return Colors.yellow.shade100;
    return Colors.red.shade100;
  }

  Widget _getCbsBadge(String text) {
    final val = double.tryParse(text.trim());
    if (val == null) return const SizedBox.shrink();

    String label;
    Color color;

    if (val < 70) {
      label = _isEnglish ? "Hypo ⚠️" : "منخفض ⚠️";
      color = Colors.red;
    } else if (val <= 140) {
      label = _isEnglish ? "Normal ✅" : "طبيعي ✅";
      color = Colors.green.shade700;
    } else if (val <= 200) {
      label = _isEnglish ? "Elevated ⚠️" : "مرتفع ⚠️";
      color = Colors.orange.shade800;
    } else {
      label = _isEnglish ? "Hyper 🚨" : "عالي جداً 🚨";
      color = Colors.red.shade900;
    }

    return Text(
      label,
      style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: color),
    );
  }

  Widget _buildDiagnosisSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _isEnglish ? "Diagnosis (التشخيص):" : "Diagnosis (التشخيص):",
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0B5345)),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _diagnosisController,
          maxLines: 2,
          decoration: InputDecoration(
            hintText: _isEnglish ? "Enter clinical diagnosis..." : "اكتب التشخيص الطبي هنا...",
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: Colors.grey.shade50,
          ),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return Column(
      children: [
        const Divider(),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            Text("EH-NUR-FRM-005 / Diabetic Chart", style: TextStyle(fontSize: 10, color: Colors.grey)),
            Text("Page 1 of 1", style: TextStyle(fontSize: 10, color: Colors.grey)),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          _isEnglish
              ? "Diabetic Chart Form - Certified System Version"
              : "نموذج مخطط السكري (Diabetic Chart) - الإصدار المعتمد لنظام السجلات الطبية",
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0B5345)),
        ),
      ],
    );
  }
}

class _RowControllers {
  final TextEditingController date = TextEditingController();
  final TextEditingController time = TextEditingController();
  final TextEditingController cbs = TextEditingController();
  final TextEditingController uriGlu = TextEditingController();
  final TextEditingController uriKet = TextEditingController();
  final TextEditingController insulin = TextEditingController();
  final TextEditingController oral = TextEditingController();
  final TextEditingController remarks = TextEditingController();
  final TextEditingController nurseSignature = TextEditingController();

  _RowControllers();

  factory _RowControllers.fromEntry(DiabeticChartEntry entry) {
    final rc = _RowControllers();
    rc.date.text = entry.date;
    rc.time.text = entry.time;
    rc.cbs.text = entry.capillaryBloodSugar;
    rc.uriGlu.text = entry.urinalysisGlucose;
    rc.uriKet.text = entry.urinalysisKetone;
    rc.insulin.text = entry.insulin;
    rc.oral.text = entry.oralHypoglycemic;
    rc.remarks.text = entry.remarks;
    rc.nurseSignature.text = entry.nurseSignature;
    return rc;
  }

  DiabeticChartEntry toEntry() {
    return DiabeticChartEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      date: date.text.trim(),
      time: time.text.trim(),
      capillaryBloodSugar: cbs.text.trim(),
      urinalysisGlucose: uriGlu.text.trim(),
      urinalysisKetone: uriKet.text.trim(),
      insulin: insulin.text.trim(),
      oralHypoglycemic: oral.text.trim(),
      remarks: remarks.text.trim(),
      nurseSignature: nurseSignature.text.trim(),
    );
  }

  void dispose() {
    date.dispose();
    time.dispose();
    cbs.dispose();
    uriGlu.dispose();
    uriKet.dispose();
    insulin.dispose();
    oral.dispose();
    remarks.dispose();
    nurseSignature.dispose();
  }
}
