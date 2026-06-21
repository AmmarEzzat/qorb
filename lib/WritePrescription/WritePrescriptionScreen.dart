
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/family/family_member_profile_sheet.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/family_cupit.dart';
import 'package:shafy/features/view_model/family_member_model.dart';
import 'package:shafy/features/view_model/record_state.dart';
import 'package:shafy/features/view_model/user_model.dart';
import '../utils/Colors.dart';
import '../utils/app_Styles.dart';
import '../utils/dialog_utils.dart';
import '../widget/custom_elevated_button.dart';
import '../widget/custom_text_field.dart';

import '../Screens/medical_profile/doctor_view_patient_profile.dart';

class WritePrescriptionScreen extends StatefulWidget {
  static const String route = "WritePrescriptionScreen";
  const WritePrescriptionScreen({super.key});

  @override
  State<WritePrescriptionScreen> createState() =>
      _WritePrescriptionScreenState();
}

class _WritePrescriptionScreenState
    extends State<WritePrescriptionScreen> {
  final diagnosisController = TextEditingController();
  final notesController = TextEditingController();
  final List<Map<String, TextEditingController>> medicines = [
    {
      'name': TextEditingController(),
      'dose': TextEditingController(),
      'timing': TextEditingController(),
      'duration': TextEditingController(),
    }
  ];

  String? selectedMemberId;
  String? selectedMemberName;

  @override
  void initState() {
    super.initState();
    // جيب أفراد أسرة المريض بعد ما الشاشة تفتح
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final patient = ModalRoute.of(context)
          ?.settings.arguments as UserModel?;
      if (patient != null) {
        context.read<FamilyCubit>().getFamilyMembersForPatient(
            patient.uid);
      }
    });
  }

  @override
  void dispose() {
    diagnosisController.dispose();
    notesController.dispose();
    for (var m in medicines) {
      m.values.forEach((c) => c.dispose());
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
    final patient = ModalRoute.of(context)
        ?.settings.arguments as UserModel?;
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
          DialogUtils.showMessage(
            context: context,
            message: "✅ تم إرسال الوصفة للمريض بنجاح\nفي انتظار موافقة المريض",
            title: "تم الإرسال",
            posActionName: "حسناً",
            posAction: () {
              if (context.mounted) Navigator.pop(context);
            },
          );
        }
        if (state is RecordsError) {
          DialogUtils.hideLoading(context);
          DialogUtils.showMessage(
            context: context,
            message: state.message,
            title: "خطأ",
            posActionName: "حسناً",
          );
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
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Patient Info + Medical Profile
                      Container(
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: Colors.grey.shade200,
                                  child: Icon(Icons.person,
                                      color: Colors.grey),
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(patient?.name ?? 'Patient',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          )),
                                      Text(
                                          "@${patient?.username ?? ''} • Age: ${patient?.age ?? ''}",
                                          style: TextStyle(
                                            color: Colors.grey,
                                            fontSize: 12,
                                          )),
                                    ],
                                  ),
                                ),
                                // زرار الملف الطبي
                                // في الـ Patient Info Card
// زرار "الملف الطبي" بيتغير حسب الاختيار

                                TextButton.icon(
                                  onPressed: () {
                                    if (selectedMemberId == null) {
                                      // المريض نفسه → ملفه في Firestore
                                      Navigator.pushNamed(
                                        context,
                                        DoctorViewPatientProfileScreen.route,
                                        arguments: patient?.uid,
                                      );
                                    } else {
                                      // فرد الأسرة → بياناته من الـ FamilyMemberModel
                                      final familyState = context.read<FamilyCubit>().state;
                                      if (familyState is FamilySuccess) {
                                        final member = familyState.members
                                            .firstWhere((m) => m.id == selectedMemberId);
                                        showModalBottomSheet(
                                          context: context,
                                          shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.vertical(
                                                  top: Radius.circular(24))),
                                          builder: (_) =>
                                              FamilyMemberProfileSheet(member: member),
                                        );
                                      }
                                    }
                                  },
                                  icon: Icon(
                                      Icons.medical_information_outlined,
                                      color: AppColors.blueColor, size: 16),
                                  label: Text(
                                      selectedMemberId == null
                                          ? "ملف المريض الطبي"
                                          : "ملف ${selectedMemberName ?? ''}",
                                      style: TextStyle(
                                          color: AppColors.blueColor, fontSize: 11)),
                                ),
                              ],
                            ),

                            Divider(height: 16),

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
                                          fontSize: 13,
                                        )),
                                    SizedBox(height: 8),

                                    // المريض نفسه
                                    _buildSelectableCard(
                                      name: patient?.name ?? '',
                                      subtitle: "المريض نفسه",
                                      isSelected: selectedMemberId == null,
                                      onTap: () => setState(() {
                                        selectedMemberId = null;
                                        selectedMemberName = null;
                                      }),
                                    ),

                                    // أفراد الأسرة
                                    if (members.isNotEmpty) ...[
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
                                          )).toList(),
                                    ],
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 16),

                      // Diagnosis
                      Container(
                        padding: EdgeInsets.all(12),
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
                                    color: AppColors.blueColor, size: 18),
                                SizedBox(width: 8),
                                Text("Diagnosis / التشخيص",
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                            SizedBox(height: 8),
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

                      SizedBox(height: 16),

                      // Medications
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Medications / الأدوية",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              )),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.greenColor,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                            icon: Icon(Icons.add,
                                color: Colors.white, size: 16),
                            label: Text("إضافة دواء",
                                style: TextStyle(color: Colors.white)),
                            onPressed: addMedicine,
                          ),
                        ],
                      ),
                      SizedBox(height: 8),

                      ListView.builder(
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
                        itemCount: medicines.length,
                        itemBuilder: (context, index) {
                          return Container(
                            margin: EdgeInsets.only(bottom: 12),
                            padding: EdgeInsets.all(12),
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
                                            color: Colors.red, size: 20),
                                      ),
                                  ],
                                ),
                                SizedBox(height: 8),
                                CustomTextField(
                                  controller: medicines[index]['name'],
                                  hintText: "e.g., Paracetamol",
                                  labelText: "اسم الدواء",
                                  labelStyle: TextStyle(
                                      color: AppColors.greyColor),
                                ),
                                SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: CustomTextField(
                                        controller:
                                        medicines[index]['dose'],
                                        hintText: "e.g., 500mg",
                                        labelText: "الجرعة",
                                        labelStyle: TextStyle(
                                            color: AppColors.greyColor),
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: CustomTextField(
                                        controller:
                                        medicines[index]['timing'],
                                        hintText: "e.g., 3 مرات",
                                        labelText: "عدد المرات",
                                        labelStyle: TextStyle(
                                            color: AppColors.greyColor),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 8),
                                CustomTextField(
                                  controller:
                                  medicines[index]['duration'],
                                  hintText: "e.g., 7 أيام",
                                  labelText: "المدة",
                                  labelStyle: TextStyle(
                                      color: AppColors.greyColor),
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                      SizedBox(height: 16),

                      // Notes
                      Container(
                        padding: EdgeInsets.all(12),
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
                            SizedBox(height: 8),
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
                    ],
                  ),
                ),
              ),

              // Save Button
              Padding(
                padding: EdgeInsets.all(16),
                child: CustomElevatedButton(
                  text: "إرسال الوصفة للمريض",
                  onbuttonClicked: () {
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
                    }).toList();

                    context.read<RecordsCubit>().savePrescription(
                      patientId: patient!.uid,
                      patientName: selectedMemberId != null
                          ? selectedMemberName ?? ''
                          : patient?.name ?? '',
                      doctorId: doctor!.uid,
                      doctorName: doctor?.name ?? '',
                      doctorSpecialization: doctor?.specialization ?? '',
                      diagnosis: diagnosisController.text,
                      medicines: medicinesList,
                      notes: notesController.text,
                      isFamilyMember: selectedMemberId != null,
                      familyMemberId: selectedMemberId ?? '',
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
        margin: EdgeInsets.only(bottom: 8),
        padding: EdgeInsets.all(12),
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
                  ? AppColors.blueColor : Colors.grey,
            ),
            SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: TextStyle(fontWeight: FontWeight.bold)),
                Text(subtitle,
                    style: TextStyle(
                        color: Colors.grey, fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}