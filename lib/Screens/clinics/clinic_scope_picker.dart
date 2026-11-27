// lib/Screens/clinics/clinic_scope_picker.dart
//
// الدكتور بيحدد المساعد هيشتغل في أنهي عيادات.
// selectedIds فاضي = كل العيادات (وده الافتراضي والمساعدين القدام).

import 'package:flutter/material.dart';
import 'package:shafy/features/clinics/model/doctor_clinic_model.dart';
import 'package:shafy/utils/Colors.dart';

class ClinicScopePicker extends StatelessWidget {
  final List<DoctorClinicModel> clinics;
  final Set<String> selectedIds;
  final ValueChanged<Set<String>> onChanged;

  const ClinicScopePicker({
    super.key,
    required this.clinics,
    required this.selectedIds,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final all = selectedIds.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RadioListTile<bool>(
          contentPadding: EdgeInsets.zero,
          dense: true,
          activeColor: AppColors.blueColor,
          value: true,
          groupValue: all,
          title: const Text('كل العيادات'),
          onChanged: (_) => onChanged(<String>{}),
        ),
        RadioListTile<bool>(
          contentPadding: EdgeInsets.zero,
          dense: true,
          activeColor: AppColors.blueColor,
          value: false,
          groupValue: all,
          title: const Text('عيادات محددة'),
          // أول ضغطة بتختار أول عيادة عشان الاختيار ميبقاش فاضي (فاضي = كله)
          onChanged: (_) => onChanged({clinics.first.id}),
        ),
        if (!all)
          for (final c in clinics)
            CheckboxListTile(
              contentPadding: const EdgeInsetsDirectional.only(start: 16),
              dense: true,
              activeColor: AppColors.blueColor,
              value: selectedIds.contains(c.id),
              title: Text(c.name),
              subtitle: c.shortLocation.isEmpty ? null : Text(c.shortLocation),
              onChanged: (checked) {
                final next = {...selectedIds};
                if (checked == true) {
                  next.add(c.id);
                } else if (next.length > 1) {
                  next.remove(c.id); // لازم تفضل عيادة واحدة على الأقل
                }
                onChanged(next);
              },
            ),
      ],
    );
  }
}