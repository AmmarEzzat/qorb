import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/appointments/widgets/pre_exam_summary_card.dart';
import 'package:shafy/Screens/diabetic_chart/diabetic_chart_screen.dart';
import 'package:shafy/Screens/diabetic_chart/diabetic_charts_screen.dart';
import 'package:shafy/features/diabetic_chart/view_model/diabetic_chart_cubit.dart';
import 'package:shafy/features/appointments/model/pre_exam_summary_model.dart';
import 'package:shafy/features/view_model/medical_profile_state.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/app_text_styles.dart';
import 'package:shafy/widget/vital_summary.dart';
import '../../utils/Colors.dart';
import '../../utils/app_Styles.dart';

class DoctorViewPatientProfileScreen extends StatefulWidget {
  static const String route = "DoctorViewPatientProfileScreen";
  const DoctorViewPatientProfileScreen({super.key});

  @override
  State<DoctorViewPatientProfileScreen> createState() =>
      _DoctorViewPatientProfileScreenState();
}

class _DoctorViewPatientProfileScreenState
    extends State<DoctorViewPatientProfileScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'DoctorViewPatientProfileScreen',
      screenClass: 'DoctorViewPatientProfileScreen',
    );
  }

  AppLocalizations get l10n => AppLocalizations.of(context)!;
  bool _loaded = false;
  String? _patientId;
  String? patientName;
  String? patientPhotoUrl;
  bool _loadingPatientInfo = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;

      final patientId =
      ModalRoute.of(context)!.settings.arguments as String;
      _patientId = patientId;

      context.read<MedicalProfileCubit>()
          .getPatientMedicalProfile(patientId);

      context.read<DiabeticChartCubit>().getPatientCharts(patientId);

      // ← جيب بيانات المريض (الاسم والصورة) من users
      _fetchPatientInfo(patientId);
    }
  }

  Future<void> _fetchPatientInfo(String patientId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(patientId)
          .get();
      if (doc.exists && mounted) {
        setState(() {
          patientName = doc.data()?['name'];
          patientPhotoUrl = doc.data()?['photoUrl'];
          _loadingPatientInfo = false;
        });
      } else {
        if (mounted) setState(() => _loadingPatientInfo = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loadingPatientInfo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: AppColors.blueColor,
          iconTheme: IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Column(
            children: [
              Text(l10n.patientProfile, style: AppStyles.semi20white),

            ],
          ),
        ),
        body: BlocBuilder<MedicalProfileCubit, MedicalProfileState>(
          builder: (context, state) {
            final patientId = _patientId;
            if (patientId == null) {
              return Center(child: CircularProgressIndicator());
            }

            if (state is MedicalProfileLoading) {
              return Center(child: CircularProgressIndicator());
            }

            if (state is MedicalProfileError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // ← صورة المريض هنا في حالة الخطأ كمان
                    CircleAvatar(
                      radius: AppSizes.avatarLG,
                      backgroundColor: Colors.white,
                      backgroundImage: patientPhotoUrl != null
                          ? NetworkImage(patientPhotoUrl!)
                          : null,
                      child: patientPhotoUrl == null
                          ? Icon(Icons.person,
                          color: AppColors.blueColor, size: 50)
                          : null,
                    ),
                    AppSpacing.hMD,
                    if (patientName != null)
                      Text(patientName!,
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: AppSizes.lg)),
                    AppSpacing.hLG,
                    Icon(Icons.medical_information_outlined,
                        size: 60, color: Colors.grey),
                    AppSpacing.hLG,
                    Text(
                      l10n.thepatienthasnotyetcompletedhismedicalfile,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              );
            }

            if (state is MedicalProfileSuccess) {
              final profile = state.profile;
              return SingleChildScrollView(
                padding: AppSpacing.cardPadding,
                child: Column(
                  children: [
                    // ← Header بصورة واسم المريض
                    Container(
                      width: double.infinity,
                      padding: AppSpacing.cardPadding,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                      ),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: AppSizes.avatarLG,
                            backgroundColor: Colors.grey.shade200,
                            backgroundImage: patientPhotoUrl != null
                                ? NetworkImage(patientPhotoUrl!)
                                : null,
                            child: patientPhotoUrl == null
                                ? Icon(Icons.person,
                                color: AppColors.blueColor, size: 50)
                                : null,
                          ),
                          AppSpacing.hMD,
                          if (patientName != null)
                            Text(patientName!,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: AppSizes.lg,
                                )),
                        ],
                      ),
                    ),

                    AppSpacing.hLG,

                    _buildCard(
                      title: l10n.basicdata,
                      icon: Icons.person_outline,
                      color: AppColors.blueColor,
                      children: [
                        _buildInfoRow(
                            l10n.gender,
                            (profile.gender == 'male' || profile.gender == 'ذكر' || profile.gender == l10n.male)
                                ? l10n.male
                                : l10n.female),
                        _buildInfoRow(l10n.bloodType, profile.bloodType),
                        _buildInfoRow(l10n.height, "${profile.height} cm"),
                        _buildInfoRow(l10n.weight, "${profile.weight} kg"),
                        _buildInfoRow(l10n.emergencyPhone,
                            profile.emergencyPhone),
                      ],
                    ),
                    AppSpacing.hLG,
                    _buildListCard(
                      title: l10n.chronicDiseases,
                      icon: Icons.monitor_heart_outlined,
                      color: Colors.red,
                      items: profile.chronicDiseases,
                      emptyText: l10n.therearenochronicdiseases,
                    ),
                    AppSpacing.hLG,
                    _buildListCard(
                      title: l10n.drugAllergies,
                      icon: Icons.warning_amber_outlined,
                      color: Colors.orange,
                      items: profile.drugAllergies,
                      emptyText: l10n.noallergies,
                      important: true,
                    ),
                    AppSpacing.hLG,
                    _buildListCard(
                      title: l10n.permanentmedications,
                      icon: Icons.medication_outlined,
                      color: AppColors.greenColor,
                      items: profile.permanentMeds,
                      emptyText: l10n.therearenopermanentmedications,
                    ),
                    AppSpacing.hLG,
                    _buildListCard(
                      title: l10n.surgeries,
                      icon: Icons.local_hospital_outlined,
                      color: Colors.purple,
                      items: profile.surgeries,
                      emptyText: l10n.nosurgicalprocedures,
                    ),
                    _buildPreExamSummariesSection(patientId),
                     _buildVitalSignsSection(patientId),
                     _buildDiabeticChartSection(patientId),
                  ],
                ),
              );
            }

            return SizedBox();
          },
        ),
      ),
    );
  }

  Widget _buildPreExamSummariesSection(String patientId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('appointments')
          .where('patientId', isEqualTo: patientId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();

        final docsWithSummary = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return data['preExamSummary'] != null;
        }).toList();

        if (docsWithSummary.isEmpty) return const SizedBox.shrink();

        docsWithSummary.sort((a, b) {
          final aTime = (a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
          final bTime = (b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
          if (aTime == null || bTime == null) return 0;
          return bTime.compareTo(aTime);
        });

        final latestData = docsWithSummary.first.data() as Map<String, dynamic>;
        final summaryMap = latestData['preExamSummary'] as Map<String, dynamic>;
        final summary = PreExamSummaryModel.fromJson(summaryMap);
        final date = latestData['date'] ?? '';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppSpacing.hLG,
            Container(
              width: double.infinity,
              padding: AppSpacing.cardPadding,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppSizes.radiusLG),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(Icons.assignment_outlined,
                            color: AppColors.blueColor, size: AppSizes.iconMD),
                        AppSpacing.wSM,
                        Text(
                            'آخر ملخص قبل الكشف \n 📋 ($date)',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: AppSizes.lg,
                            color: AppColors.blueColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppSpacing.hMD,
                  PreExamSummaryCard(
                    summary: summary,
                    patientName: patientName,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCard({
    required String title,
    required IconData icon,
    required Color color,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: AppSizes.iconMD),
              AppSpacing.wSM,
              Text(title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: AppSizes.lg,
                    color: color,
                  )),
            ],
          ),
          Divider(height: AppSizes.spaceXX),
          ...children,
        ],
      ),
    );
  }
  Widget _buildVitalSignsSection(String patientId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: AppSizes.spaceLG),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(AppSizes.spaceLG),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppSizes.radiusLG),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.monitor_heart_outlined,
                      color: AppColors.blueColor,
                      size: AppSizes.iconMD),
                  AppSpacing.wSM,
                  Text(l10n.healthmeasurements,
                      style: AppTextStyles.h4.copyWith(
                          color: AppColors.blueColor)),
                ],
              ),
              AppSpacing.hMD,

              // ← كل نوع قياس
              ...['blood_pressure', 'sugar',
                'temperature', 'weight', 'oxygen']
                  .map((type) => VitalSummary(
                  patientId: patientId,
                  type: type)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppSizes.spaceSM),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(color: Colors.grey, fontSize: AppSizes.md)),
          Text(value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: AppSizes.md,
              )),
        ],
      ),
    );
  }

  Widget _buildListCard({
    required String title,
    required IconData icon,
    required Color color,
    required List<String> items,
    required String emptyText,
    bool important = false,
  }) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: important && items.isNotEmpty
            ? Colors.orange.shade50
            : Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
        border: important && items.isNotEmpty
            ? Border.all(color: Colors.orange.shade300)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: AppSizes.iconMD),
              AppSpacing.wSM,
              Text(title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: AppSizes.lg,
                    color: color,
                  )),
            ],
          ),
          AppSpacing.hMD,
          if (items.isEmpty)
            Text(emptyText,
                style: TextStyle(color: Colors.grey, fontSize: AppSizes.md))
          else
            Wrap(
              spacing: AppSizes.spaceSM,
              runSpacing: AppSizes.spaceSM,
              children: items.map((item) => Container(
                padding: EdgeInsets.symmetric(
                    horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceXS),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                  border: Border.all(
                      color: color.withOpacity(0.3)),
                ),
                child: Text(item,
                    style: TextStyle(
                      color: color,
                      fontSize: AppSizes.sm,
                      fontWeight: FontWeight.w500,
                    )),
              )).toList(),
            ),
        ],
      ),
    );
  }



  Widget _buildDiabeticChartSection(String patientId) {
    return Padding(
      padding: EdgeInsets.only(top: AppSizes.spaceLG),
      child: Container(
        width: double.infinity,
        padding: AppSpacing.cardPadding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppSizes.radiusLG),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.monitor_heart,
                  color: const Color(0xFF0B5345),
                  size: AppSizes.iconMD,
                ),
                AppSpacing.wSM,
                const Expanded(
                  child: Text(
                    'تقارير السكري (Diabetic Reports)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Color(0xFF0B5345),
                    ),
                  ),
                ),
              ],
            ),
            AppSpacing.hMD,
            BlocBuilder<DiabeticChartCubit, DiabeticChartState>(
              builder: (context, state) {
                final chartsCount =
                    (state is DiabeticChartsLoaded) ? state.charts.length : 0;

                return Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0B5345),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppSizes.radiusMD),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pushNamed(
                            context,
                            DiabeticChartScreen.route,
                            arguments: {
                              'patientId': patientId,
                              'patientName': patientName ?? '',
                            },
                          );
                        },
                        icon: const Icon(Icons.add_circle_outline, size: 20),
                        label: const Text(
                          'إنشاء تقرير سكري جديد',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ),
                    ),
                    AppSpacing.hSM,
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0B5345),
                          side: const BorderSide(
                              color: Color(0xFF0B5345), width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppSizes.radiusMD),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pushNamed(
                            context,
                            DiabeticChartsScreen.route,
                            arguments: {
                              'patientId': patientId,
                              'patientName': patientName ?? '',
                              'isDoctorView': true,
                            },
                          );
                        },
                        icon: const Icon(Icons.history_edu, size: 20),
                        label: Text(
                          'عرض كافة تقارير السكري السابقة ($chartsCount)',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }


}
