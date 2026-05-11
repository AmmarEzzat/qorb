import 'package:flutter/material.dart';
import '../../../utils/Colors.dart';
import '../../../utils/app_Styles.dart';
import '../../../widget/custom_elevated_button.dart';
import '../../../widget/custom_text_field.dart';

class WritePrescriptionScreen extends StatefulWidget {
  static const String route = "WritePrescriptionScreen";

  const WritePrescriptionScreen({super.key});

  @override
  State<WritePrescriptionScreen> createState() =>
      _WritePrescriptionScreenState();
}

class _WritePrescriptionScreenState extends State<WritePrescriptionScreen> {
  final diagnosisController = TextEditingController();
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
    setState(() {
      medicines.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return SafeArea(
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
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Ahmad Hassan",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  )),
                              Text("@ahmad_h • Age: 34",
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 12,
                                  )),
                            ],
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
                                labelStyle:
                                TextStyle(color: AppColors.greyColor),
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
                                labelStyle:
                                TextStyle(color: AppColors.greyColor),
                              ),
                            ],
                          ),
                        );
                      },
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
                  // بعدين Firebase
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}