import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/appointments/model/pre_exam_summary_model.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/app_spacing.dart';

class PreExamQuestionnaireSheet extends StatefulWidget {
  final String appointmentId;
  final PreExamSummaryModel? initialSummary;

  const PreExamQuestionnaireSheet({
    super.key,
    required this.appointmentId,
    this.initialSummary,
  });

  static Future<void> show(
    BuildContext context, {
    required String appointmentId,
    PreExamSummaryModel? initialSummary,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: PreExamQuestionnaireSheet(
          appointmentId: appointmentId,
          initialSummary: initialSummary,
        ),
      ),
    );
  }

  @override
  State<PreExamQuestionnaireSheet> createState() =>
      _PreExamQuestionnaireSheetState();
}

class _PreExamQuestionnaireSheetState
    extends State<PreExamQuestionnaireSheet> {
  final List<String> _commonSymptoms = [
    'حرارة / سخونية',
    'صداع',
    'كحة / سعال',
    'ضيق تنفس',
    'إرهاق وتعب عام',
    'آلام بالبطن / مغص',
    'غثيان / إسهال',
    'آلام بالمفاصل والعظام',
    'احتقان بالحلق',
    'دوخة / عدم اتزان',
  ];

  final List<String> _durations = [
    'اليوم',
    'منذ يومين',
    'منذ ٣ - ٥ أيام',
    'منذ أسبوع',
    'أكثر من أسبوع',
  ];

  final List<Map<String, dynamic>> _severities = [
    {'label': 'خفيف', 'color': Colors.green},
    {'label': 'متوسط', 'color': Colors.orange},
    {'label': 'شديد', 'color': Colors.red},
  ];

  late Set<String> _selectedSymptoms;
  final TextEditingController _customSymptomController =
      TextEditingController();
  late String _selectedDuration;
  late String _selectedSeverity;
  final TextEditingController _chronicMedsController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'PreExamQuestionnaireSheet',
      screenClass: 'PreExamQuestionnaireSheet',
    );
    final initial = widget.initialSummary;
    _selectedSymptoms = initial != null ? Set.from(initial.symptoms) : {};
    _selectedDuration =
        (initial != null && initial.duration.isNotEmpty)
            ? initial.duration
            : _durations.first;
    _selectedSeverity =
        (initial != null && initial.severity.isNotEmpty)
            ? initial.severity
            : 'متوسط';
    _chronicMedsController.text = initial?.chronicDiseases ?? initial?.medications ?? '';
    _notesController.text = initial?.additionalNotes ?? '';
  }

  @override
  void dispose() {
    _customSymptomController.dispose();
    _chronicMedsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _saveSummary() async {
    final customSymptom = _customSymptomController.text.trim();
    if (customSymptom.isNotEmpty) {
      _selectedSymptoms.add(customSymptom);
    }

    if (_selectedSymptoms.isEmpty &&
        _notesController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى اختيار العرض الرئيسى أو كتابة ملاحظات'),
        ),
      );
      return;
    }

    setState(() => _saving = true);

    final summary = PreExamSummaryModel(
      symptoms: _selectedSymptoms.toList(),
      duration: _selectedDuration,
      severity: _selectedSeverity,
      chronicDiseases: _chronicMedsController.text.trim(),
      medications: _chronicMedsController.text.trim(),
      additionalNotes: _notesController.text.trim(),
    );

    try {
      await context.read<AppointmentCubit>().savePreExamSummary(
            appointmentId: widget.appointmentId,
            summary: summary,
          );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حفظ وإرسال ملخص قبل الكشف بنجاح! ✅'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusXXL),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle & Header
          Container(
            margin: EdgeInsets.only(top: AppSizes.spaceMD, bottom: AppSizes.spaceSM),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSizes.spaceLG),
            child: Row(
              children: [
                Icon(Icons.assignment_outlined,
                    color: AppColors.blueColor, size: AppSizes.iconMD),
                AppSpacing.wSM,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ملخص ما قبل الكشف 📋',
                        style: TextStyle(
                          fontSize: AppSizes.lg,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'ساعد الطبيب بالتعرف على أعراضك قبل الدخول',
                        style: TextStyle(
                          fontSize: AppSizes.xs,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(),

          // Form Body
          Expanded(
            child: SingleChildScrollView(
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Symptoms selection
                  _sectionHeader('الأعراض والشكوى الحالية 🩺', Colors.blue.shade800),
                  AppSpacing.hSM,
                  Wrap(
                    spacing: AppSizes.spaceSM,
                    runSpacing: AppSizes.spaceSM,
                    children: _commonSymptoms.map((symptom) {
                      final isSelected = _selectedSymptoms.contains(symptom);
                      return FilterChip(
                        selected: isSelected,
                        label: Text(symptom),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontSize: AppSizes.sm,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        selectedColor: AppColors.blueColor,
                        backgroundColor: Colors.grey.shade100,
                        checkmarkColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.blueColor
                                : Colors.grey.shade300,
                          ),
                        ),
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedSymptoms.add(symptom);
                            } else {
                              _selectedSymptoms.remove(symptom);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  AppSpacing.hMD,
                  TextField(
                    controller: _customSymptomController,
                    keyboardType: TextInputType.text,
                    textAlign: TextAlign.right,
                    decoration: InputDecoration(
                      hintText: 'عرض آخر غير مذكور؟ اكتبه هنا...',
                      hintStyle: TextStyle(
                        color: Colors.grey,
                        fontSize: AppSizes.sm,
                      ),
                      prefixIcon: const Icon(Icons.add_circle_outline,
                          color: AppColors.blueColor),
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(AppSizes.radiusMD),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: AppSizes.spaceMD,
                        vertical: AppSizes.spaceSM,
                      ),
                    ),
                  ),

                  AppSpacing.hLG,

                  // 2. Symptoms Onset / Duration
                  _sectionHeader('منذ متى بدأت الأعراض؟ ⏱️', Colors.orange.shade800),
                  AppSpacing.hSM,
                  Wrap(
                    spacing: AppSizes.spaceSM,
                    runSpacing: AppSizes.spaceSM,
                    children: _durations.map((duration) {
                      final isSelected = _selectedDuration == duration;
                      return ChoiceChip(
                        selected: isSelected,
                        label: Text(duration),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontSize: AppSizes.sm,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        selectedColor: Colors.orange.shade700,
                        backgroundColor: Colors.grey.shade100,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                        ),
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _selectedDuration = duration);
                          }
                        },
                      );
                    }).toList(),
                  ),

                  AppSpacing.hLG,

                  // 3. Severity Level
                  _sectionHeader('شدة الأعراض / الألم ⚡', Colors.red.shade800),
                  AppSpacing.hSM,
                  Row(
                    children: _severities.map((item) {
                      final String label = item['label'];
                      final Color color = item['color'];
                      final isSelected = _selectedSeverity == label;
                      return Expanded(
                        child: Container(
                          margin: EdgeInsets.symmetric(
                              horizontal: AppSizes.spaceXS),
                          child: ChoiceChip(
                            selected: isSelected,
                            label: SizedBox(
                              width: double.infinity,
                              child: Text(
                                label,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : color,
                                  fontWeight: FontWeight.bold,
                                  fontSize: AppSizes.md,
                                ),
                              ),
                            ),
                            selectedColor: color,
                            backgroundColor: color.withOpacity(0.1),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppSizes.radiusMD),
                              side: BorderSide(
                                color: color,
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            onSelected: (selected) {
                              if (selected) {
                                setState(() => _selectedSeverity = label);
                              }
                            },
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  AppSpacing.hLG,

                  // 4. Chronic Diseases & Medications
                  _sectionHeader(
                      'أمراض مزمنة أو أدوية يتم تناولها حالياً (إن وجد) 💊',
                      Colors.purple.shade800),
                  AppSpacing.hSM,
                  TextField(
                    controller: _chronicMedsController,
                    maxLines: 2,
                    minLines: 1,
                    keyboardType: TextInputType.multiline,
                    textAlign: TextAlign.right,
                    decoration: InputDecoration(
                      hintText: 'مثل: ضغط، سكر، أدوية حساسية...',
                      hintStyle: TextStyle(
                        color: Colors.grey,
                        fontSize: AppSizes.sm,
                      ),
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(AppSizes.radiusMD),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                  ),

                  AppSpacing.hLG,

                  // 5. Additional Notes
                  _sectionHeader(
                      'ملاحظات إضافية للطبيب 📝', Colors.teal.shade800),
                  AppSpacing.hSM,
                  TextField(
                    controller: _notesController,
                    maxLines: 3,
                    minLines: 1,
                    keyboardType: TextInputType.multiline,
                    textAlign: TextAlign.right,
                    decoration: InputDecoration(
                      hintText: 'أي تفاصيل أخرى ترغب في مشاركتها مع الدكتور...',
                      hintStyle: TextStyle(
                        color: Colors.grey,
                        fontSize: AppSizes.sm,
                      ),
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(AppSizes.radiusMD),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                  ),

                  AppSpacing.hLG,
                ],
              ),
            ),
          ),

          // Save Button
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: AppSizes.btnLG,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.blueColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                  ),
                ),
                onPressed: _saving ? null : _saveSummary,
                child: _saving
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    :  Text(
                        'حفظ وإرسال للدكتور 🚀',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: AppSizes.md,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, Color color) {
    return Text(
      title,
      style: TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: AppSizes.md,
        color: color,
      ),
    );
  }
}
