import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/medical_profile/doctor_view_patient_profile.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/record_state.dart';

import 'package:shafy/features/view_model/user_model.dart';

import '../utils/Colors.dart';
import '../utils/app_Styles.dart';
import '../utils/dialog_utils.dart';
import '../widget/custom_elevated_button.dart';
import '../widget/custom_text_field.dart';

class WritePrescriptionScreen extends StatefulWidget {
  static const String route = "WritePrescriptionScreen";

  const WritePrescriptionScreen({super.key});

  @override
  State<WritePrescriptionScreen> createState() =>
      _WritePrescriptionScreenState();
}

class _WritePrescriptionScreenState extends State<WritePrescriptionScreen> {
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

  @override
  Widget build(BuildContext context) {
    // جيب الـ patient من الـ arguments
    final patient = ModalRoute.of(context)?.settings.arguments as UserModel?;
    final doctor = context.read<AuthCubit>().currentUser;

    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return BlocListener<RecordsCubit, RecordsState>(
      // في الـ BlocListener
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
            title: "تم الإرسال",
            message:
            "✅ تم إرسال الوصفة للمريض بنجاح\nفي انتظار موافقة المريض",
            posActionName: "حسناً",
            posAction: () {
              Navigator.pop(context);
            },
          );
        }

        if (state is RecordsError) {
          DialogUtils.hideLoading(context);

          DialogUtils.showMessage(
            context: context,
            title: "خطأ",
            message: state.message,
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
                      // Patient Info Card
                      Container(
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: Colors.grey.shade200,
                              child: Icon(Icons.person, color: Colors.grey),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      patient?.name ?? 'Patient',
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
                        TextButton.icon(
                          onPressed: () {
                            Navigator.pushNamed(
                              context,
                              DoctorViewPatientProfileScreen.route,
                              arguments: patient?.uid,
                            );
                          },
                          icon: Icon(Icons.medical_information_outlined,
                              color: AppColors.blueColor, size: 16),
                          label: Text("الملف الطبي",
                              style: TextStyle(
                                color: AppColors.blueColor,
                                fontSize: 12,
                              )),
                        )],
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
                                    style: TextStyle(fontWeight: FontWeight.bold)),
                              ],
                            ),
                            SizedBox(height: 8),
                            CustomTextField(
                              controller: diagnosisController,
                              hintText: "Enter diagnosis...",
                              maxLines: 4,
                              labelStyle: TextStyle(color: AppColors.greyColor),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 16),

                      // Medications Header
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
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            icon: Icon(Icons.add, color: Colors.white, size: 16),
                            label: Text("Add Medicine",
                                style: TextStyle(color: Colors.white)),
                            onPressed: addMedicine,
                          ),
                        ],
                      ),

                      SizedBox(height: 8),

                      // Medicines List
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
                                    Text("Medicine ${index + 1}",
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
                                  labelText: "Medicine Name / اسم الدواء",
                                  labelStyle: TextStyle(
                                      color: AppColors.greyColor),
                                ),
                                SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: CustomTextField(
                                        controller: medicines[index]['dose'],
                                        hintText: "e.g., 500mg",
                                        labelText: "Dose / الجرعة",
                                        labelStyle: TextStyle(
                                            color: AppColors.greyColor),
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: CustomTextField(
                                        controller: medicines[index]['timing'],
                                        hintText: "e.g., 3x/day",
                                        labelText: "Timing / الموعد",
                                        labelStyle: TextStyle(
                                            color: AppColors.greyColor),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 8),
                                CustomTextField(
                                  controller: medicines[index]['duration'],
                                  hintText: "e.g., 7 days",
                                  labelText: "Duration / المدة",
                                  labelStyle: TextStyle(
                                      color: AppColors.greyColor),
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                      SizedBox(height: 16),

                      // Doctor Notes
                      Container(
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Doctor's Notes / ملاحظات",
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            SizedBox(height: 8),
                            CustomTextField(
                              controller: notesController,
                              hintText: "Enter notes...",
                              maxLines: 3,
                              labelStyle: TextStyle(color: AppColors.greyColor),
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
                  text: "Save Prescription / حفظ الوصفة",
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

                    // تحويل الأدوية لـ List
                    final medicinesList = medicines.map((m) => {
                      'name': m['name']!.text,
                      'dose': m['dose']!.text,
                      'timing': m['timing']!.text,
                      'duration': m['duration']!.text,
                    }).toList();

                    // حفظ في Firebase
                    context.read<RecordsCubit>().savePrescription(

                      patientId: patient!.uid,
                      patientName: patient.name ?? '',

                      doctorId: doctor!.uid,
                      doctorName: doctor.name ?? '',
                      doctorSpecialization: doctor.specialization ?? '',
                      diagnosis: diagnosisController.text,
                      medicines: medicinesList,
                      notes: notesController.text,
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
}