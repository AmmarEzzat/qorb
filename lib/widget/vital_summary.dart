// Widget مصغر لعرض آخر قياس
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_text_styles.dart';
import 'package:shafy/widget/once_stream_builder.dart';



class VitalSummary extends StatelessWidget {
  final String patientId;
  final String type;

  const VitalSummary({
    super.key,
    required this.patientId,
    required this.type,
  });

  String get _label => {
    'blood_pressure': 'ضغط الدم',
    'sugar': 'السكر',
    'temperature': 'الحرارة',
    'weight': 'الوزن',
    'oxygen': 'الأكسجين',
  }[type] ??
      type;

  String get _unit => {
    'blood_pressure': 'mmHg',
    'sugar': 'mg/dL',
    'temperature': '°C',
    'weight': 'kg',
    'oxygen': '%',
  }[type] ??
      '';

  Color get _color => {
    'blood_pressure': Colors.red,
    'sugar': Colors.orange,
    'temperature': Colors.blue,
    'weight': Colors.purple,
    'oxygen': Colors.teal,
  }[type] ??
      Colors.grey;

  IconData get _icon => {
    'blood_pressure': Icons.favorite_outline,
    'sugar': Icons.water_drop_outlined,
    'temperature': Icons.thermostat_outlined,
    'weight': Icons.monitor_weight_outlined,
    'oxygen': Icons.air_outlined,
  }[type] ??
      Icons.health_and_safety_outlined;

  @override
  Widget build(BuildContext context) {
    return OnceStreamBuilder<QuerySnapshot>(
      identity: '${patientId}_$type',
      createStream: () => FirebaseFirestore.instance
          .collection('vital_signs')
          .where('patientId', isEqualTo: patientId)
          .where('type', isEqualTo: type)
          .orderBy('date', descending: true)
          .limit(1)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs;
        final doc = docs != null && docs.isNotEmpty ? docs.first : null;

        final rawData = doc?.data();
        final data = rawData is Map<String, dynamic> ? rawData : null;
        final value = data?['value'];

        final rawDate = data?['date'];
        final date = rawDate is Timestamp ? rawDate.toDate() : null;

        return Container(
          margin: EdgeInsets.only(bottom: AppSizes.spaceSM),
          padding: EdgeInsets.all(AppSizes.spaceMD),
          decoration: BoxDecoration(
            color: _color.withOpacity(0.05),
            borderRadius: BorderRadius.circular(AppSizes.radiusMD),
            border: Border.all(
              color: _color.withOpacity(0.2),
            ),
          ),
          child: Row(
            children: [
              Icon(
                _icon,
                color: _color,
                size: AppSizes.iconSM,
              ),
              AppSpacing.wMD,
              Expanded(
                child: Text(
                  _label,
                  style: AppTextStyles.bodyMD,
                ),
              ),
              if (value != null) ...[
                Flexible(
                  child: Text(
                    '$value $_unit',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: AppTextStyles.bodyMD.copyWith(
                      color: _color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                AppSpacing.wXS,
                if (date != null)
                  Text(
                    '${date.day}/${date.month}',
                    style: AppTextStyles.bodySM,
                  ),
              ] else
                Text(
                  'لا يوجد',
                  style: AppTextStyles.bodySM,
                ),
            ],
          ),
        );
      },
    );
  }
}
