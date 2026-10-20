import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../utils/Colors.dart';
import '../../utils/app_sizes.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_spacing.dart';

class VitalSignsScreen extends StatefulWidget {
  static const String route = "VitalSignsScreen";
  const VitalSignsScreen({super.key});

  @override
  State<VitalSignsScreen> createState() =>
      _VitalSignsScreenState();
}

class _VitalSignsScreenState extends State<VitalSignsScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'VitalSignsScreen',
      screenClass: 'VitalSignsScreen',
    );
  }

  final String uid = FirebaseAuth.instance.currentUser!.uid;

  final List<Map<String, dynamic>> _vitalTypes = [
    {
      'type': 'blood_pressure',
      'label': 'ضغط الدم',
      'icon': Icons.favorite_outline,
      'color': Colors.red,
      'unit': 'mmHg',
      'hint': '120/80',
      'normal': '90/60 - 120/80',
    },
    {
      'type': 'sugar',
      'label': 'السكر في الدم',
      'icon': Icons.water_drop_outlined,
      'color': Colors.orange,
      'unit': 'mg/dL',
      'hint': '100',
      'normal': '70 - 100 (صيام)',
    },
    {
      'type': 'temperature',
      'label': 'درجة الحرارة',
      'icon': Icons.thermostat_outlined,
      'color': Colors.blue,
      'unit': '°C',
      'hint': '37.0',
      'normal': '36.1 - 37.2',
    },
    {
      'type': 'weight',
      'label': 'الوزن',
      'icon': Icons.monitor_weight_outlined,
      'color': Colors.purple,
      'unit': 'kg',
      'hint': '70',
      'normal': 'حسب الطول والعمر',
    },
    {
      'type': 'oxygen',
      'label': 'الأكسجين في الدم',
      'icon': Icons.air_outlined,
      'color': Colors.teal,
      'unit': '%',
      'hint': '98',
      'normal': '95 - 100%',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: AppColors.greenColor,
        iconTheme: IconThemeData(color: Colors.white),
        centerTitle: true,
        title: Column(
          children: [
            Text("Vital Signs", style: AppTextStyles.h3White),
            Text("القياسات الصحية",
                style: AppTextStyles.bodyMDWhite),
          ],
        ),
      ),
      body: ListView.builder(
        padding: EdgeInsets.all(AppSizes.spaceLG),
        itemCount: _vitalTypes.length,
        itemBuilder: (_, i) => _VitalCard(
          vital: _vitalTypes[i],
          patientId: uid,
        ),
      ),
    );
  }
}

class _VitalCard extends StatefulWidget {
  final Map<String, dynamic> vital;
  final String patientId;

  const _VitalCard({
    required this.vital,
    required this.patientId,
  });

  @override
  State<_VitalCard> createState() => _VitalCardState();
}

class _VitalCardState extends State<_VitalCard> {
  final _controller = TextEditingController();
  bool _isExpanded = false;
  bool _saving = false;
  late final Stream<QuerySnapshot> _readingsStream;

  @override
  void initState() {
    super.initState();
    _readingsStream = FirebaseFirestore.instance
        .collection('vital_signs')
        .where('patientId', isEqualTo: widget.patientId)
        .where('type', isEqualTo: widget.vital['type'])
        .orderBy('date', descending: true)
        .limit(10)
        .snapshots();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _addReading() async {
    if (_controller.text.trim().isEmpty) return;
    setState(() => _saving = true);

    try {
      await FirebaseFirestore.instance
          .collection('vital_signs')
          .add({
        'patientId': widget.patientId,
        'type': widget.vital['type'],
        'label': widget.vital['label'],
        'value': _controller.text.trim(),
        'unit': widget.vital['unit'],
        'date': Timestamp.now(),
      });

      _controller.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text("✅ تم حفظ القياس"),
                backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text("حدث خطأ، حاول مرة أخرى"),
                backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.vital['color'] as Color;

    return StreamBuilder<QuerySnapshot>(
      stream: _readingsStream,
      builder: (context, snapshot) {
        final readings = snapshot.data?.docs ?? [];
        final lastReading = readings.isNotEmpty
            ? readings.first.data() as Map<String, dynamic>
            : null;

        return Container(
          margin: EdgeInsets.only(bottom: AppSizes.spaceMD),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppSizes.radiusLG),
          ),
          child: Column(
            children: [
              // ← Header
              GestureDetector(
                onTap: () =>
                    setState(() => _isExpanded = !_isExpanded),
                child: Padding(
                  padding: EdgeInsets.all(AppSizes.spaceLG),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(AppSizes.spaceMD),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(
                              AppSizes.radiusMD),
                        ),
                        child: Icon(widget.vital['icon'],
                            color: color,
                            size: AppSizes.iconMD),
                      ),
                      AppSpacing.wMD,
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(widget.vital['label'],
                                style: AppTextStyles.h4),
                            if (lastReading != null)
                              Text(
                                  "${lastReading['value']} "
                                      "${widget.vital['unit']}",
                                  style: AppTextStyles.bodyMD
                                      .copyWith(
                                      color: color,
                                      fontWeight: FontWeight.bold))
                            else
                              Text("لا يوجد قياسات بعد",
                                  style: AppTextStyles.bodyGrey),
                          ],
                        ),
                      ),
                      Icon(
                          _isExpanded
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          color: Colors.grey),
                    ],
                  ),
                ),
              ),

              // ← Expanded
              if (_isExpanded) ...[
                Divider(height: 1, color: Colors.grey.shade100),
                Padding(
                  padding: EdgeInsets.all(AppSizes.spaceLG),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Normal Range
                      Container(
                        padding: EdgeInsets.all(AppSizes.spaceMD),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(
                              AppSizes.radiusMD),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline,
                                size: AppSizes.iconSM,
                                color: Colors.grey),
                            AppSpacing.wSM,
                            Text(
                                "الطبيعي: ${widget.vital['normal']}",
                                style: AppTextStyles.bodySM),
                          ],
                        ),
                      ),

                      AppSpacing.hMD,

                      // Add Reading
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              keyboardType:
                              TextInputType.text,
                              decoration: InputDecoration(
                                hintText: widget.vital['hint'],
                                suffixText:
                                widget.vital['unit'],
                                border: OutlineInputBorder(
                                    borderRadius:
                                    BorderRadius.circular(
                                        AppSizes.radiusMD)),
                                contentPadding:
                                EdgeInsets.symmetric(
                                    horizontal:
                                    AppSizes.spaceMD,
                                    vertical:
                                    AppSizes.spaceSM),
                              ),
                            ),
                          ),
                          AppSpacing.wSM,
                          SizedBox(
                            width: AppSizes.btnMD,
                            height: AppSizes.btnMD,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: color,
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(
                                        AppSizes.radiusMD)),
                              ),
                              onPressed: _saving
                                  ? null : _addReading,
                              child: _saving
                                  ? SizedBox(
                                  width: 20, height: 20,
                                  child:
                                  CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2))
                                  : Icon(Icons.add,
                                  color: Colors.white),
                            ),
                          ),
                        ],
                      ),

                      // History
                      if (readings.isNotEmpty) ...[
                        AppSpacing.hMD,
                        Text("آخر القياسات",
                            style: AppTextStyles.labelLG),
                        AppSpacing.hSM,
                        ...readings.take(5).map((r) {
                          final data = r.data()
                          as Map<String, dynamic>;
                          final date =
                          (data['date'] as Timestamp)
                              .toDate();
                          return Container(
                            margin: EdgeInsets.only(
                                bottom: AppSizes.spaceXS),
                            padding: EdgeInsets.symmetric(
                                horizontal: AppSizes.spaceMD,
                                vertical: AppSizes.spaceXS),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.05),
                              borderRadius:
                              BorderRadius.circular(
                                  AppSizes.radiusSM),
                              border: Border.all(
                                  color: color.withOpacity(0.2)),
                            ),
                            child: Row(
                              mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                    "${data['value']} "
                                        "${widget.vital['unit']}",
                                    style: AppTextStyles.bodyMD
                                        .copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: color)),
                                Text(
                                    "${date.day}/${date.month}"
                                        "/${date.year}",
                                    style: AppTextStyles.bodySM),
                              ],
                            ),
                          );
                        }).toList(),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}