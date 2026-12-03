import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../features/view_model/record_model.dart';
import '../../utils/Colors.dart';
import '../../utils/app_sizes.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_spacing.dart';

class PrescriptionCard extends StatelessWidget {
  final RecordModel record;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const PrescriptionCard({
    super.key,
    required this.record,
    required this.onTap,
    this.onDelete,
  });

  Future<void> _shareWithDoctor(BuildContext context) async {
    // ← اختار دكتور من قائمة الدكاترة
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppSizes.radiusXXL))),
      builder: (_) => _SelectDoctorSheet(),
    );

    if (result == null) return;

    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final userDoc = await FirebaseFirestore.instance
          .collection('users').doc(uid).get();
      final patientName = userDoc.data()?['name'] ?? 'مريض';

      final doctorId = result['doctorId']?.toString();
      final doctorName = result['doctorName']?.toString();

      if (doctorId == null || doctorName == null) return;

      // ← تحقق لو بعتها قبل كده
      final existing = await FirebaseFirestore.instance
          .collection('shared_prescriptions')
          .where('fromPatientId', isEqualTo: uid)
          .where('toDoctorId', isEqualTo: doctorId)
          .where('recordId', isEqualTo: record.id)
          .get();

      if (existing.docs.isNotEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text(
                      "✅ الروشتة مشاركة بالفعل مع "
                          "د. $doctorName"),
                  backgroundColor: Colors.orange));
        }
        return;
      }

      await FirebaseFirestore.instance
          .collection('shared_prescriptions')
          .add({
        'fromPatientId': uid,
        'patientName': patientName,
        'toDoctorId': doctorId,
        'toDoctorName': doctorName,
        'recordId': record.id,
        'status': 'pending',
        'sharedAt': Timestamp.now(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(
                    "✅ تم مشاركة الروشتة مع "
                        "د. $doctorName"),
                backgroundColor: Colors.green));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text("حدث خطأ، حاول مرة أخرى"),
                backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.only(bottom: AppSizes.spaceMD),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
      ),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
        child: Container(
          padding: EdgeInsets.all(AppSizes.spaceMD),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSizes.radiusLG),
              border: Border(
                  right: BorderSide(
                      color: AppColors.greenColor, width: 4))),
          child: Row(
            children: [
              // Icon
              Container(
                width: AppSizes.avatarLG,
                height: AppSizes.avatarLG,
                decoration: BoxDecoration(
                    color: AppColors.greenColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(
                        AppSizes.radiusMD)),
                child: Icon(Icons.description_outlined,
                    color: AppColors.greenColor,
                    size: AppSizes.iconMD),
              ),
              AppSpacing.wMD,

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(record.diagnosis,
                        style: AppTextStyles.h4,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    AppSpacing.hXS,
                    Text("د. ${record.doctorName}",
                        style: AppTextStyles.bodyGreen),
                    AppSpacing.hXS,
                    Row(
                      children: [
                        Icon(Icons.medication_outlined,
                            size: 12, color: Colors.grey),
                        AppSpacing.wXS,
                        Text(
                            "${record.medicines.length} أدوية",
                            style: AppTextStyles.bodySM),
                        AppSpacing.wMD,
                        Icon(Icons.calendar_today_outlined,
                            size: 12, color: Colors.grey),
                        AppSpacing.wXS,
                        Text(
                            "${record.date.day}/"
                                "${record.date.month}/"
                                "${record.date.year}",
                            style: AppTextStyles.bodySM),
                      ],
                    ),
                  ],
                ),
              ),

              // Actions
              Column(
                children: [
                  Icon(Icons.arrow_forward_ios,
                      size: AppSizes.xs, color: Colors.grey),
                  AppSpacing.hSM,
                  // ← Share Button
                  // IconButton(
                  //     onPressed: () => _shareWithDoctor(context),
                  //     visualDensity: VisualDensity.compact,
                  //     tooltip: "شارك مع دكتور",
                  //     icon: Icon(Icons.share_outlined,
                  //         size: AppSizes.iconSM,
                  //         color: Colors.purple)),
                  if (onDelete != null) ...[
                    IconButton(
                        onPressed: onDelete,
                        visualDensity: VisualDensity.compact,
                        tooltip: "حذف",
                        icon: Icon(Icons.delete_outline,
                            size: AppSizes.iconSM,
                            color: Colors.red.shade300)),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ━━━ Doctor Selector Sheet ━━━
class _SelectDoctorSheet extends StatefulWidget {
  @override
  State<_SelectDoctorSheet> createState() =>
      _SelectDoctorSheetState();
}

class _SelectDoctorSheetState extends State<_SelectDoctorSheet> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _doctors = [];
  List<Map<String, dynamic>> _filtered = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadDoctors();
  }

  Future<void> _loadDoctors() async {
    try {
      final result = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'doctor')
          .get();

      setState(() {
        _doctors = result.docs.map((d) {
          final data = Map<String, dynamic>.from(d.data());
          data['id'] = d.id;
          return data;
        }).toList();
        _filtered = _doctors;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  void _filter(String query) {
    setState(() {
      _filtered = query.isEmpty
          ? _doctors
          : _doctors.where((d) =>
      (d['name'] ?? '').toLowerCase()
          .contains(query.toLowerCase()) ||
          (d['specialization'] ?? '').toLowerCase()
              .contains(query.toLowerCase())).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      expand: false,
      builder: (_, sc) => Column(
        children: [
          // Handle
          Center(
              child: Container(
                  margin: EdgeInsets.only(top: AppSizes.spaceMD),
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2)))),
          AppSpacing.hMD,

          Padding(
            padding: EdgeInsets.symmetric(
                horizontal: AppSizes.spaceLG),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("اختر الطبيب",
                    style: AppTextStyles.h3),
                AppSpacing.hMD,
                TextField(
                  controller: _searchController,
                  onChanged: _filter,
                  decoration: InputDecoration(
                      hintText: "ابحث بالاسم أو التخصص...",
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                              AppSizes.radiusMD)),
                      contentPadding: EdgeInsets.symmetric(
                          vertical: AppSizes.spaceSM)),
                ),
              ],
            ),
          ),

          AppSpacing.hSM,
          Divider(height: 1),

          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                ? Center(child: Text("لا يوجد دكاترة"))
                : ListView.builder(
              controller: sc,
              padding: EdgeInsets.symmetric(
                  horizontal: AppSizes.spaceLG,
                  vertical: AppSizes.spaceSM),
              itemCount: _filtered.length,
              itemBuilder: (_, i) {
                final doc = _filtered[i];
                return ListTile(
                  leading: CircleAvatar(
                      backgroundColor:
                      AppColors.blueColor.withOpacity(0.1),
                      backgroundImage: doc['photoUrl'] != null
                          ? NetworkImage(doc['photoUrl'])
                          : null,
                      child: doc['photoUrl'] == null
                          ? Icon(Icons.person,
                          color: AppColors.blueColor)
                          : null),
                  title: Text("د. ${doc['name'] ?? ''}",
                      style: AppTextStyles.h4),
                  subtitle: Text(
                      doc['specialization'] ?? '',
                      style: AppTextStyles.bodyGreen),
                  onTap: () => Navigator.pop(context, {
                    'doctorId': doc['id'].toString(),
                    'doctorName': (doc['name'] ?? '').toString(),
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}