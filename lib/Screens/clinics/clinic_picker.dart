// lib/Screens/clinics/clinic_picker.dart
//
// بيظهر للمريض في DoctorDetailsScreen: كل عيادات الدكتور بالعنوان والسعر
// والأيام، والمريض يختار هيحجز في أنهي واحدة.

import 'package:flutter/material.dart';
import 'package:shafy/features/clinics/model/doctor_clinic_model.dart';
import 'package:shafy/features/clinics/view_model/clinics_cubit.dart'
    show kDayNamesAr;
import 'package:shafy/utils/Colors.dart';

class ClinicPicker extends StatelessWidget {
  final List<DoctorClinicModel> clinics;
  final String? selectedId;
  final ValueChanged<DoctorClinicModel> onSelect;

  const ClinicPicker({
    super.key,
    required this.clinics,
    required this.selectedId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          clinics.length > 1 ? 'اختار العيادة' : 'العيادة',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        const SizedBox(height: 10),
        for (final c in clinics) _tile(c),
      ],
    );
  }

  Widget _tile(DoctorClinicModel c) {
    final selected = c.id == selectedId;
    final days = c.workingDays.map((d) => kDayNamesAr[d]).join(' · ');
    final where = [c.shortLocation, c.address]
        .where((s) => s.trim().isNotEmpty)
        .join(' - ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => onSelect(c),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.greenColor.withValues(alpha: 0.07)
                : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.greenColor : Colors.grey.shade300,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected ? AppColors.greenColor : Colors.grey,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 15)),
                    if (where.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.location_on_outlined,
                              size: 15, color: Colors.grey.shade500),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(where,
                                style: TextStyle(
                                    color: Colors.grey.shade700,
                                    fontSize: 12.5,
                                    height: 1.35)),
                          ),
                        ],
                      ),
                    ],
                    if (days.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(days,
                          style: TextStyle(
                              color: Colors.grey.shade600, fontSize: 12)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${c.consultationFee.toStringAsFixed(0)} جنيه',
                      style: TextStyle(
                          color: AppColors.greenColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 15)),
                  Text('سعر الكشف',
                      style: TextStyle(
                          color: Colors.grey.shade500, fontSize: 10.5)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}