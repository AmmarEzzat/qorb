// lib/Screens/organization/widgets/assignment_terms_form.dart
//
// شروط شغل الدكتور في عيادة مؤسسة: سعر الكشف + أيام الشغل + المواعيد.
// المؤسسة هي اللي بتحددها (في الدعوة، أو بتعدّلها بعد القبول). الدكتور مبيعدّلش فيها.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/organization/model/organization_model.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/utils/Colors.dart';

/// أكواد الأيام زي ما الـ AppointmentCubit بيستخدمها (_getDayCode).
const List<MapEntry<String, String>> kWeekDays = [
  MapEntry('SAT', 'السبت'),
  MapEntry('SUN', 'الأحد'),
  MapEntry('MON', 'الاثنين'),
  MapEntry('TUE', 'الثلاثاء'),
  MapEntry('WED', 'الأربعاء'),
  MapEntry('THU', 'الخميس'),
  MapEntry('FRI', 'الجمعة'),
];

class AssignmentTerms {
  double consultationFee;
  double followUpFee;
  List<String> workingDays;
  String startTime; // HH:mm
  String endTime; // HH:mm
  int appointmentDuration; // دقايق

  AssignmentTerms({
    this.consultationFee = 0,
    this.followUpFee = 0,
    List<String>? workingDays,
    this.startTime = '09:00',
    this.endTime = '17:00',
    this.appointmentDuration = 30,
  }) : workingDays = workingDays ?? [];

  factory AssignmentTerms.fromAssignment(DoctorClinicAssignmentModel a) {
    return AssignmentTerms(
      consultationFee: a.consultationFee,
      followUpFee: a.followUpFee,
      workingDays: [...a.workingDays],
      startTime: a.startTime.isEmpty ? '09:00' : a.startTime,
      endTime: a.endTime.isEmpty ? '17:00' : a.endTime,
      appointmentDuration: a.appointmentDuration,
    );
  }

  int _mins(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  /// null = سليم، غير كده رسالة الخطأ.
  String? validate() {
    if (consultationFee <= 0) return 'اكتب سعر الكشف';
    if (workingDays.isEmpty) return 'اختار يوم شغل واحد على الأقل';
    if (_mins(endTime) <= _mins(startTime)) {
      return 'وقت النهاية لازم يكون بعد وقت البداية';
    }
    return null;
  }
}

class AssignmentTermsForm extends StatefulWidget {
  /// الفورم بيعدّل الـ object ده مباشرة، فاقراه من برّه وقت الحفظ.
  final AssignmentTerms terms;
  final VoidCallback? onChanged;

  const AssignmentTermsForm({super.key, required this.terms, this.onChanged});

  @override
  State<AssignmentTermsForm> createState() => _AssignmentTermsFormState();
}

class _AssignmentTermsFormState extends State<AssignmentTermsForm> {
  late final TextEditingController _fee;
  late final TextEditingController _follow;

  static const _durations = [15, 20, 30, 45, 60];

  AssignmentTerms get t => widget.terms;

  @override
  void initState() {
    super.initState();
    _fee = TextEditingController(
        text: t.consultationFee > 0 ? t.consultationFee.toStringAsFixed(0) : '');
    _follow = TextEditingController(
        text: t.followUpFee > 0 ? t.followUpFee.toStringAsFixed(0) : '');
  }

  @override
  void dispose() {
    _fee.dispose();
    _follow.dispose();
    super.dispose();
  }

  void _changed() {
    widget.onChanged?.call();
    setState(() {});
  }

  Future<void> _pickTime(bool isStart) async {
    final parts = (isStart ? t.startTime : t.endTime).split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime:
      TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
    );
    if (picked == null) return;
    final v =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    if (isStart) {
      t.startTime = v;
    } else {
      t.endTime = v;
    }
    _changed();
  }

  InputDecoration _dec(String label) => InputDecoration(
    labelText: label,
    suffixText: 'جنيه',
    isDense: true,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );

  Widget _timeBox(String label, String value, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text(label,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
              Text(value,
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: AppColors.blueColor)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _fee,
                keyboardType: TextInputType.number,
                decoration: _dec('سعر الكشف'),
                onChanged: (v) {
                  t.consultationFee = double.tryParse(v.trim()) ?? 0;
                  widget.onChanged?.call();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _follow,
                keyboardType: TextInputType.number,
                decoration: _dec('سعر المراجعة'),
                onChanged: (v) {
                  t.followUpFee = double.tryParse(v.trim()) ?? 0;
                  widget.onChanged?.call();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('أيام الشغل',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final d in kWeekDays)
              FilterChip(
                label: Text(d.value),
                selected: t.workingDays.contains(d.key),
                selectedColor: AppColors.blueColor.withValues(alpha: 0.18),
                onSelected: (sel) {
                  if (sel) {
                    t.workingDays.add(d.key);
                  } else {
                    t.workingDays.remove(d.key);
                  }
                  _changed();
                },
              ),
          ],
        ),
        const SizedBox(height: 14),
        const Text('مواعيد الشغل',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        const SizedBox(height: 8),
        Row(
          children: [
            _timeBox('من', t.startTime, () => _pickTime(true)),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text('←', style: TextStyle(color: Colors.grey)),
            ),
            _timeBox('لحد', t.endTime, () => _pickTime(false)),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('مدة الكشف:',
                style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
            for (final m in _durations)
              ChoiceChip(
                label: Text('$m د'),
                selected: t.appointmentDuration == m,
                selectedColor: AppColors.blueColor.withValues(alpha: 0.18),
                onSelected: (_) {
                  t.appointmentDuration = m;
                  _changed();
                },
              ),
          ],
        ),
      ],
    );
  }
}

/// شيت تعديل شروط دكتور موجود (لمدير المؤسسة). اربطه بزرار "تعديل الشروط"
/// جنب كل دكتور في شاشة دكاترة المؤسسة.
Future<void> showEditAssignmentTermsSheet(
    BuildContext context,
    DoctorClinicAssignmentModel assignment,
    ) async {
  final cubit = context.read<OrganizationCubit>();
  final terms = AssignmentTerms.fromAssignment(assignment);

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (sheetCtx) {
      String? error;
      return StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'شروط د. ${assignment.doctorName}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 18),
                ),
                Text(
                  '${assignment.branchName} — ${assignment.clinicName}',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
                const SizedBox(height: 16),
                AssignmentTermsForm(
                  terms: terms,
                  onChanged: () {
                    if (error != null) setSheet(() => error = null);
                  },
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(error!,
                      style: const TextStyle(color: Colors.red, fontSize: 13)),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.blueColor,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      final err = terms.validate();
                      if (err != null) {
                        setSheet(() => error = err);
                        return;
                      }
                      cubit.updateAssignmentTerms(
                        assignmentId: assignment.id,
                        consultationFee: terms.consultationFee,
                        followUpFee: terms.followUpFee,
                        workingDays: terms.workingDays,
                        startTime: terms.startTime,
                        endTime: terms.endTime,
                        appointmentDuration: terms.appointmentDuration,
                      );
                      Navigator.pop(sheetCtx);
                    },
                    child: const Text('حفظ الشروط',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}