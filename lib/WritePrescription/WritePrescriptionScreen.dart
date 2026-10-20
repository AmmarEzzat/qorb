import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/family/family_member_profile_sheet.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/family_cupit.dart';
import 'package:shafy/features/view_model/family_member_model.dart';
import 'package:shafy/features/view_model/record_model.dart';
import 'package:shafy/features/view_model/record_state.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/prescription_print_helper.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/app_text_styles.dart';
import 'package:shafy/utils/dialog_utils.dart';
import 'package:shafy/widget/custom_elevated_button.dart';
import 'package:shafy/widget/custom_text_field.dart';
import 'package:shafy/widget/generic_search_field.dart';
import 'package:shafy/utils/drug_database_helper.dart';
import 'package:shafy/Screens/medical_profile/doctor_view_patient_profile.dart';

class WritePrescriptionScreen extends StatefulWidget {
  static const String route = "WritePrescriptionScreen";
  const WritePrescriptionScreen({super.key});

  @override
  State<WritePrescriptionScreen> createState() =>
      _WritePrescriptionScreenState();
}

class _WritePrescriptionScreenState
    extends State<WritePrescriptionScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'WritePrescriptionScreen',
      screenClass: 'WritePrescriptionScreen',
    );
  }

  bool _hasFollowUp = false;
  int _followUpDays = 7;
  final _followUpController = TextEditingController();
  final diagnosisController = TextEditingController();
  final notesController = TextEditingController();
  AppLocalizations get l10n => AppLocalizations.of(context)!;

  // New Fields
  final List<TextEditingController> _testControllers = [];
  final List<TextEditingController> _scanControllers = [];
  bool _hasWoundCare = false;
  int _woundChangeDays = 1;
  final _woundCareInstructionsController = TextEditingController();

  // ← دول بدل ما نعمل cast لـ UserModel مباشرة من الـ arguments
  String? selectedPatientId;
  String? selectedPatientName;
  UserModel? patient; // ← بيتجاب بـ fetch لو محتاج بيانات إضافية (username, age, photo)
  bool _initialized = false;
  bool _loadingPatient = false;

  final List<Map<String, TextEditingController>> medicines = [
    {
      'name': TextEditingController(),
      'dose': TextEditingController(),
      'timing': TextEditingController(),
      'duration': TextEditingController(),
      'instructions': TextEditingController(),
    }
  ];

  String? selectedMemberId;
  String? selectedMemberName;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)?.settings.arguments;

      print('DEBUG args type: ${args.runtimeType}');
      print('DEBUG args: $args');

      if (args is UserModel) {
        // ← من السيرش
        patient = args;
        selectedPatientId = args.uid;
        selectedPatientName = args.name;
      } else if (args is Map) {
        // ← من الـ Appointment
        selectedPatientId = args['patientId']?.toString();
        selectedPatientName = args['patientName']?.toString();
        _fetchPatient();
      }

      if (selectedPatientId != null &&
          selectedPatientId!.isNotEmpty) {
        context.read<FamilyCubit>()
            .getFamilyMembersForPatient(selectedPatientId!);
      }
    }
  }

  Future<void> _fetchPatient() async {
    if (selectedPatientId == null || selectedPatientId!.isEmpty) return;
    setState(() => _loadingPatient = true);
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(selectedPatientId)
          .get();
      if (doc.exists && mounted) {
        setState(() {
          patient = UserModel.fromJson(doc.data()!, doc.id);
          _loadingPatient = false;
        });
      } else {
        if (mounted) setState(() => _loadingPatient = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loadingPatient = false);
    }
  }

  @override
  void dispose() {
    diagnosisController.dispose();
    notesController.dispose();
    _followUpController.dispose();
    _woundCareInstructionsController.dispose();
    for (var m in medicines) {
      m.values.forEach((c) => c.dispose());
    }
    for (var c in _testControllers) {
      c.dispose();
    }
    for (var c in _scanControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void addMedicine() {
    setState(() {
      medicines.add({
        'name': TextEditingController(),
        'dose': TextEditingController(),
        'timing': TextEditingController(),
        'duration': TextEditingController(),
        'instructions': TextEditingController(),
      });
    });
  }

  void removeMedicine(int index) {
    setState(() => medicines.removeAt(index));
  }

  String _getRelation(String relation) {
    return {
      'son': 'ابن',
      'daughter': 'ابنة',
      'wife': 'زوجة',
      'husband': 'زوج',
      'mother': 'أم',
      'father': 'أب',
      'brother': 'أخ',
      'sister': 'أخت',
    }[relation] ?? relation;
  }

  @override
  Widget build(BuildContext context) {
    // ← شيلنا أي cast هنا، بنعتمد على selectedPatientId/Name و patient (nullable)
    final doctor = context.read<AuthCubit>().currentUser;
    var height = MediaQuery.of(context).size.height;

    return BlocListener<RecordsCubit, RecordsState>(
      listener: (context, state) {
        if (state is RecordsLoading) {
          DialogUtils.showLoading(
            context: context,
            message: "جاري إرسال الوصفة...",
          );
        }
        if (state is PrescriptionSuccess) {
          DialogUtils.hideLoading(context);
          Future.microtask(() {
            if (!context.mounted) return;

            final doctor = context.read<AuthCubit>().currentUser;
            final medicinesList = medicines.map((m) => {
              'name': m['name']!.text,
              'dose': m['dose']!.text,
              'timing': m['timing']!.text,
              'duration': m['duration']!.text,
              'instructions': m['instructions']!.text,
            }).toList();

            final tests = _testControllers.map((c) => c.text).where((t) => t.isNotEmpty).toList();
            final scans = _scanControllers.map((c) => c.text).where((s) => s.isNotEmpty).toList();

            final tempRecord = RecordModel(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              patientId: selectedPatientId ?? '',
              patientName: selectedMemberId != null
                  ? (selectedMemberName ?? '')
                  : (selectedPatientName ?? patient?.name ?? ''),
              doctorId: doctor?.uid ?? '',
              doctorName: doctor?.name ?? '',
              doctorSpecialization: doctor?.specialization ?? '',
              diagnosis: diagnosisController.text,
              notes: notesController.text,
              status: 'pending',
              date: DateTime.now(),
              medicines: medicinesList,
              requiredTests: tests,
              requiredScans: scans,
              hasFollowUp: _hasFollowUp,
              followUpDays: _followUpDays,
              followUpNotes: _followUpController.text,
            );

            DialogUtils.showMessage(
              context: context,
              message: "✅ تم إرسال الوصفة للمريض بنجاح",
              title: "تم الإرسال",
              posActionName: "حسناً",
              negActionName: "🖨️ طباعة الروشتة",
              posAction: () {
                if (context.mounted) {
                  final cubit = context.read<RecordsCubit>();
                  Navigator.pop(context);
                  cubit.getDoctorRecords(silent: true);
                }
              },
              negAction: () {
                PrescriptionPrintHelper.printPrescription(context, tempRecord);
                if (context.mounted) {
                  final cubit = context.read<RecordsCubit>();
                  Navigator.pop(context);
                  cubit.getDoctorRecords(silent: true);
                }
              },
            );
          });
        }
        if (state is RecordsError) {
          DialogUtils.hideLoading(context);
          Future.microtask(() {
            if (!context.mounted) return;
            DialogUtils.showMessage(
              context: context,
              message: state.message,
              title: "خطأ",
              posActionName: "حسناً",
            );
          });
        }
      },
      child: SafeArea(
        child: Scaffold(
          backgroundColor: Colors.grey.shade100,
          appBar: AppBar(
            backgroundColor: AppColors.blueColor,
            iconTheme: IconThemeData(color: Colors.white),
            centerTitle: true,
            title: Column(
              children: [
                Text("Write Prescription", style: AppStyles.semi20white),
                Text("كتابة وصفة طبية", style: AppStyles.w800white),
              ],
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Patient Info + Medical Profile
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: AppSizes.avatarSM,
                                  backgroundColor: Colors.grey.shade200,
                                  backgroundImage: patient?.photoUrl != null
                                      ? NetworkImage(patient!.photoUrl!)
                                      : null,
                                  child: patient?.photoUrl == null
                                      ? Icon(Icons.person, color: Colors.grey)
                                      : null,
                                ),
                                AppSpacing.wMD,
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          _loadingPatient
                                              ? '...'
                                              : (selectedPatientName ??
                                              patient?.name ?? 'Patient'),
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: AppSizes.lg,
                                          )),
                                      Text(
                                          patient != null
                                              ? "@${patient?.username ?? ''} • Age: ${patient?.age ?? ''}"
                                              : "",
                                          style: TextStyle(
                                            color: Colors.grey,
                                            fontSize: AppSizes.sm,
                                          )),
                                    ],
                                  ),
                                ),

                                Expanded(
                                  child: TextButton.icon(
                                    onPressed: () {
                                      if (selectedPatientId == null) return;

                                      if (selectedMemberId == null) {
                                        Navigator.pushNamed(
                                          context,
                                          DoctorViewPatientProfileScreen.route,
                                          arguments: selectedPatientId,
                                        );
                                      } else {
                                        final familyState = context.read<FamilyCubit>().state;

                                        if (familyState is FamilySuccess) {
                                          final member = familyState.members.firstWhere(
                                                (m) => m.id == selectedMemberId,
                                          );

                                          showModalBottomSheet(
                                            context: context,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.vertical(
                                                top: Radius.circular(AppSizes.radiusXL),
                                              ),
                                            ),
                                            builder: (_) => FamilyMemberProfileSheet(
                                              member: member,
                                            ),
                                          );
                                        }
                                      }
                                    },
                                    icon: Icon(
                                      Icons.medical_information_outlined,
                                      color: AppColors.blueColor,
                                      size: AppSizes.iconSM,
                                    ),
                                    label: Text(
                                      selectedMemberId == null
                                          ? "ملف المريض الطبي"
                                          : "ملف ${selectedMemberName ?? ''}",
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: AppColors.blueColor,
                                        fontSize: AppSizes.xs,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            Divider(height: AppSizes.spaceLG),

                            // Family Member Selector
                            BlocBuilder<FamilyCubit, FamilyState>(
                              builder: (context, familyState) {
                                List<FamilyMemberModel> members = [];
                                if (familyState is FamilySuccess) {
                                  members = familyState.members;
                                }

                                return Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text("الوصفة لـ:",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: AppSizes.md,
                                        )),
                                    AppSpacing.hSM,

                                    // المريض نفسه
                                    _buildSelectableCard(
                                      name: selectedPatientName ??
                                          patient?.name ?? '',
                                      subtitle: "المريض نفسه",
                                      isSelected: selectedMemberId == null,
                                      onTap: () => setState(() {
                                        selectedMemberId = null;
                                        selectedMemberName = null;
                                      }),
                                    ),

                                    // أفراد الأسرة
                                    if (members.isNotEmpty)
                                      ...members.map((member) =>
                                          _buildSelectableCard(
                                            name: member.name,
                                            subtitle:
                                            "${_getRelation(member.relation)} • ${member.age} سنة",
                                            isSelected:
                                            selectedMemberId == member.id,
                                            onTap: () => setState(() {
                                              selectedMemberId = member.id;
                                              selectedMemberName = member.name;
                                            }),
                                          )),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      AppSpacing.hLG,

                      // Diagnosis
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.description_outlined,
                                    color: AppColors.blueColor, size: AppSizes.iconSM),
                                AppSpacing.wSM,
                                Text("Diagnosis / التشخيص",
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                            AppSpacing.wSM,
                            CustomTextField(
                              controller: diagnosisController,
                              hintText: "Enter diagnosis...",
                              maxLines: 4,
                              labelStyle: TextStyle(
                                  color: AppColors.greyColor),
                            ),
                          ],
                        ),
                      ),

                      AppSpacing.hLG,

                      // Medications
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              "Medications / الأدوية",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: AppSizes.lg,
                              ),
                            ),
                          ),

                          const SizedBox(width: 8),

                          // استخدام Flexible أو تحديد مقاس يمنع الـ Layout Crash
                          Flexible(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.greenColor,
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
                              ),
                              icon: Icon(Icons.add,
                                  color: Colors.white, size: AppSizes.iconSM),
                              label: const Text("إضافة دواء",
                                  style: TextStyle(color: Colors.white, fontSize: 12)),
                              onPressed: addMedicine,
                            ),
                          ),
                        ],
                      ),
                      AppSpacing.hSM,

                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: medicines.length,
                        itemBuilder: (context, index) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text("دواء ${index + 1}",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey,
                                        )),
                                    if (medicines.length > 1)
                                      InkWell(
                                        onTap: () => removeMedicine(index),
                                        child: Icon(Icons.delete_outline,
                                            color: Colors.red, size: AppSizes.iconMD),
                                      ),
                                  ],
                                ),
                                AppSpacing.hSM,
                                GenericSearchField(
                                  controller: medicines[index]['name']!,
                                  labelText: "اسم الدواء",
                                  hintText: "e.g., Paracetamol",
                                  prefixIcon: Icons.medication_outlined,
                                  searchCallback: DrugDatabaseHelper.searchDrugs,
                                  onItemSelected: (drug) {
                                    setState(() {
                                      medicines[index]['name']!.text = drug['name_en'];
                                    });
                                  },
                                  itemBuilder: (drug) => ListTile(
                                    dense: true,
                                    title: Text(drug['name_en'], style: const TextStyle(fontWeight: FontWeight.bold)),
                                    subtitle: Text("${drug['scientific_name']} | ${drug['manufacturer']}", 
                                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                                  ),
                                ),
                                AppSpacing.hSM,
                                Row(
                                  children: [
                                    Expanded(
                                      child: CustomTextField(
                                        controller:
                                        medicines[index]['dose'],
                                        keyboardType: TextInputType.text,
                                        hintText: "e.g., 500mg",
                                        labelText: "الجرعة",
                                        labelStyle: TextStyle(
                                            color: AppColors.greyColor),
                                      ),
                                    ),
                                    AppSpacing.wSM,
                                    Expanded(
                                      child: CustomTextField(
                                        controller:
                                        medicines[index]['timing'],
                                        keyboardType: TextInputType.text,
                                        hintText: "e.g., 3 مرات",
                                        labelText: "عدد المرات",
                                        labelStyle: TextStyle(
                                            color: AppColors.greyColor),
                                      ),
                                    ),
                                  ],
                                ),
                                AppSpacing.hSM,
                                CustomTextField(
                                  controller:
                                  medicines[index]['duration'],
                                  keyboardType: TextInputType.text,
                                  hintText: "مثال: 7 أيام",
                                  labelText: "المدة",
                                  labelStyle: TextStyle(
                                      color: AppColors.greyColor),
                                ),
                                AppSpacing.hSM,
                                CustomTextField(
                                  controller:
                                  medicines[index]['instructions'],
                                  keyboardType: TextInputType.text,
                                  hintText: "مثال: بعد الأكل / قبل الأكل / عند اللزوم",
                                  labelText: "تعليمات الدواء",
                                  labelStyle: TextStyle(
                                      color: AppColors.greyColor),
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                      AppSpacing.hLG,

                      // ━━━ Required Tests ━━━
                      _sectionTitle("Required Tests / تحاليل مطلوبة", Icons.biotech_outlined, AppColors.blueColor, () {
                        setState(() => _testControllers.add(TextEditingController()));
                      }),
                      AppSpacing.hSM,
                      ...List.generate(_testControllers.length, (index) => _dynamicSearchField(
                          _testControllers[index], 
                          "اسم التحليل (مثال: CBC)", 
                          Icons.biotech_outlined,
                          DrugDatabaseHelper.searchLabs,
                          () {
                            setState(() => _testControllers.removeAt(index));
                          })),
                      if (_testControllers.isEmpty) _emptyPlaceholder("لا يوجد تحاليل مطلوبة"),
                      AppSpacing.hLG,

                      // ━━━ Required Scans ━━━
                      _sectionTitle("Required Scans / أشعة مطلوبة", Icons.image_search_outlined, AppColors.blueColor, () {
                        setState(() => _scanControllers.add(TextEditingController()));
                      }),
                      AppSpacing.hSM,
                      ...List.generate(_scanControllers.length, (index) => _dynamicSearchField(
                          _scanControllers[index], 
                          "اسم الأشعة (مثال: أشعة مقطعية على العظام)",
                          Icons.image_search_outlined,
                          DrugDatabaseHelper.searchRadiology,
                          () {
                            setState(() => _scanControllers.removeAt(index));
                          })),
                      if (_scanControllers.isEmpty) _emptyPlaceholder("لا يوجد أشعة مطلوبة"),
                      AppSpacing.hLG,

                      // ━━━ Wound Care ━━━
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.healing_outlined, color: AppColors.greenColor, size: AppSizes.iconSM),
                                    AppSpacing.wSM,
                                    Text("Wound Care / العناية بالجرح", style: TextStyle(fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                Switch(
                                  value: _hasWoundCare,
                                  activeColor: AppColors.greenColor,
                                  onChanged: (v) => setState(() => _hasWoundCare = v),
                                ),
                              ],
                            ),
                            if (_hasWoundCare) ...[
                              AppSpacing.hMD,
                              Text("تغيير الضمادة كل:", style: AppTextStyles.bodySM),
                              AppSpacing.hSM,
                              Row(
                                children: [
                                  _woundDayChip("يومياً", 1),
                                  _woundDayChip("يومين", 2),
                                  _woundDayChip("3 أيام", 3),
                                  _woundDayChip("أسبوع", 7),
                                ],
                              ),
                              AppSpacing.hMD,
                              CustomTextField(
                                controller: _woundCareInstructionsController,
                                hintText: "تعليمات العناية بالجرح...",
                                labelText: "التعليمات",
                                maxLines: 2,
                                labelStyle: TextStyle(color: AppColors.greyColor),
                              ),
                            ],
                          ],
                        ),
                      ),
                      AppSpacing.hLG,

                      // Notes
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("ملاحظات الطبيب",
                                style: TextStyle(
                                    fontWeight: FontWeight.bold)),
                            AppSpacing.hSM,
                            CustomTextField(
                              controller: notesController,
                              hintText: "Enter notes...",
                              maxLines: 3,
                              labelStyle: TextStyle(
                                  color: AppColors.greyColor),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.all(AppSizes.spaceLG),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text("موعد المراجعة",
                                    style: AppTextStyles.h4),
                                Switch(
                                  value: _hasFollowUp,
                                  activeColor: AppColors.blueColor,
                                  onChanged: (v) =>
                                      setState(() => _hasFollowUp = v),
                                ),
                              ],
                            ),

                            if (_hasFollowUp) ...[
                              AppSpacing.hMD,
                              Text("راجعني بعد:",
                                  style: AppTextStyles.bodyMD),
                              AppSpacing.hSM,

                              Row(
                                children: [
                                  _dayChip("3 أيام", 3),
                                  _dayChip("أسبوع", 7),
                                  _dayChip("أسبوعين", 14),
                                  _dayChip("شهر", 30),
                                ],
                              ),

                              AppSpacing.hSM,

                              TextField(
                                controller: _followUpController,
                                keyboardType: TextInputType.text,
                                decoration: InputDecoration(
                                  hintText: "ملاحظات للمراجعة...",
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                          AppSizes.radiusMD)),
                                ),
                              ),

                              AppSpacing.hMD,

                              Container(
                                padding: EdgeInsets.all(AppSizes.spaceMD),
                                decoration: BoxDecoration(
                                  color: AppColors.blueColor.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(
                                      AppSizes.radiusMD),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.event_outlined,
                                        color: AppColors.blueColor,
                                        size: AppSizes.iconSM),
                                    AppSpacing.wSM,
                                    Text(
                                        "موعد المراجعة: ${_getFollowUpDate()}",
                                        style: AppTextStyles.bodyBlue),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Save Button
              Padding(
                padding: const EdgeInsets.all(16),
                child: CustomElevatedButton(
                  text: "إرسال الوصفة للمريض",
                  onbuttonClicked: () {

                    if (selectedPatientId == null ||
                        selectedPatientId!.isEmpty) {
                      DialogUtils.showMessage(
                        context: context,
                        message: "تعذر تحديد المريض",
                        title: "خطأ",
                        posActionName: "حسناً",
                      );
                      return;
                    }
                    if (diagnosisController.text.isEmpty) {
                      DialogUtils.showMessage(
                        context: context,
                        message: "من فضلك ادخل التشخيص",
                        title: "خطأ",
                        posActionName: "حسناً",
                      );
                      return;
                    }

                    final medicinesList = medicines.map((m) => {
                      'name': m['name']!.text,
                      'dose': m['dose']!.text,
                      'timing': m['timing']!.text,
                      'duration': m['duration']!.text,
                      'instructions': m['instructions']!.text,
                    }).toList();

                    final tests = _testControllers.map((c) => c.text).where((t) => t.isNotEmpty).toList();
                    final scans = _scanControllers.map((c) => c.text).where((s) => s.isNotEmpty).toList();

                    context.read<RecordsCubit>().savePrescription(
                      patientId: selectedPatientId!,
                      patientName: selectedMemberId != null
                          ? (selectedMemberName ?? '')
                          : (selectedPatientName ?? patient?.name ?? ''),
                      doctorId: doctor!.uid,
                      doctorName: doctor.name ?? '',
                      doctorSpecialization: doctor.specialization ?? '',
                      diagnosis: diagnosisController.text,
                      medicines: medicinesList,
                      notes: notesController.text,
                      isFamilyMember: selectedMemberId != null,
                      familyMemberId: selectedMemberId ?? '',
                      requiredTests: tests,
                      requiredScans: scans,
                      hasWoundCare: _hasWoundCare,
                      woundChangeDays: _woundChangeDays,
                      woundCareInstructions: _woundCareInstructionsController.text,
                      hasFollowUp: _hasFollowUp,
                      followUpDate: _hasFollowUp ? DateTime.now().add(Duration(days: _followUpDays)) : null,
                      followUpDays: _followUpDays,
                      followUpNotes: _followUpController.text,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectableCard({
    required String name,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.blueColor.withOpacity(0.1)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.blueColor
                : Colors.grey.shade300,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              color: isSelected
                  ? AppColors.blueColor
                  : Colors.grey,
            ),

            AppSpacing.wMD,

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),

                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: AppSizes.sm,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

          ],
        ),
      ),
    );
  }
  Widget _dayChip(String label, int days) {
    final selected = _followUpDays == days;
    return GestureDetector(
      onTap: () => setState(() => _followUpDays = days),
      child: Container(
        margin: EdgeInsets.only(right: AppSizes.spaceXS),
        padding: EdgeInsets.symmetric(
            horizontal: AppSizes.spaceMD,
            vertical: AppSizes.spaceXS),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.blueColor : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(AppSizes.radiusXXL),
          border: Border.all(
              color: selected
                  ? AppColors.blueColor : Colors.grey.shade300),
        ),
        child: Text(label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.grey,
              fontSize: AppSizes.sm,
              fontWeight: selected
                  ? FontWeight.bold : FontWeight.normal,
            )),
      ),
    );
  }

  Widget _woundDayChip(String label, int days) {
    final selected = _woundChangeDays == days;
    return GestureDetector(
      onTap: () => setState(() => _woundChangeDays = days),
      child: Container(
        margin: EdgeInsets.only(right: AppSizes.spaceXS),
        padding: EdgeInsets.symmetric(
            horizontal: AppSizes.spaceMD,
            vertical: AppSizes.spaceXS),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.greenColor : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(AppSizes.radiusXXL),
          border: Border.all(
              color: selected
                  ? AppColors.greenColor : Colors.grey.shade300),
        ),
        child: Text(label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.grey,
              fontSize: AppSizes.sm,
              fontWeight: selected
                  ? FontWeight.bold : FontWeight.normal,
            )),
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon, Color color, VoidCallback onAdd) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Icon(icon, color: color, size: AppSizes.iconSM),
              AppSpacing.wSM,
              Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.md)),
            ],
          ),
        ),
        IconButton(
          onPressed: onAdd,
          icon: Icon(Icons.add_circle_outline, color: AppColors.greenColor),
        ),
      ],
    );
  }

  Widget _dynamicSearchField(
    TextEditingController controller, 
    String hint, 
    IconData icon,
    Future<List<Map<String, dynamic>>> Function(String) searchFn,
    VoidCallback onRemove
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: GenericSearchField(
              controller: controller,
              labelText: hint,
              hintText: hint,
              prefixIcon: icon,
              searchCallback: searchFn,
              onItemSelected: (item) {
                controller.text = item['name'] ?? item['name_en'] ?? '';
              },
              itemBuilder: (item) => ListTile(
                dense: true,
                title: Text(item['name'] ?? item['name_en'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: item['category'] != null ? Text(item['category'], style: const TextStyle(fontSize: 11)) : null,
              ),
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: Icon(Icons.remove_circle_outline, color: Colors.red.shade300),
          ),
        ],
      ),
    );
  }

  Widget _emptyPlaceholder(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Center(
        child: Text(text, style: TextStyle(color: Colors.grey, fontSize: AppSizes.sm)),
      ),
    );
  }

  String _getFollowUpDate() {
    final date = DateTime.now().add(
        Duration(days: _followUpDays));
    return '${date.day}/${date.month}/${date.year}';
  }
}
