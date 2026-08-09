import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/medical_profile_model.dart';
import 'package:shafy/features/view_model/medical_profile_state.dart';
import '../../Screens/HomeScreens/Patient_Home/patient_home_screen.dart';
import '../../utils/Colors.dart';
import '../../utils/app_Styles.dart';
import '../../utils/dialog_utils.dart';
import '../../widget/custom_elevated_button.dart';
import '../../widget/custom_text_field.dart';

class MedicalProfileSetupScreen extends StatefulWidget {
  static const String route = "MedicalProfileSetupScreen";
  const MedicalProfileSetupScreen({super.key});

  @override
  State<MedicalProfileSetupScreen> createState() =>
      _MedicalProfileSetupScreenState();
}

class _MedicalProfileSetupScreenState
    extends State<MedicalProfileSetupScreen> {
  final heightController = TextEditingController();
  final weightController = TextEditingController();
  final emergencyController = TextEditingController();
  final _addController = TextEditingController();

  String selectedGender = 'male';
  String selectedBloodType = 'A+';
  List<String> chronicDiseases = [];
  List<String> drugAllergies = [];
  List<String> surgeries = [];
  List<String> permanentMeds = [];
  bool _isEditMode = false;
  bool _dataLoaded = false;

  final List<String> bloodTypes = [
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'
  ];

  @override
  void initState() {
    super.initState();
    context.read<MedicalProfileCubit>().getMyMedicalProfile();
  }

  @override
  void dispose() {
    heightController.dispose();
    weightController.dispose();
    emergencyController.dispose();
    _addController.dispose();
    super.dispose();
  }

  void _populateData(MedicalProfileModel profile) {
    if (_dataLoaded) return;
    _dataLoaded = true;
    setState(() {
      heightController.text = profile.height.toString();
      weightController.text = profile.weight.toString();
      emergencyController.text = profile.emergencyPhone;
      selectedGender = profile.gender;
      selectedBloodType = profile.bloodType;
      chronicDiseases = List.from(profile.chronicDiseases);
      drugAllergies = List.from(profile.drugAllergies);
      surgeries = List.from(profile.surgeries);
      permanentMeds = List.from(profile.permanentMeds);
      _isEditMode = true;
    });
  }

  void _showAddDialog(String title, List<String> list) {
    _addController.clear();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("إضافة $title"),
        content: TextField(
          controller: _addController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: "اكتب هنا...",
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("إلغاء")),
          ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.greenColor),
              onPressed: () {
                if (_addController.text.isNotEmpty) {
                  setState(() => list.add(_addController.text.trim()));
                }
                Navigator.pop(context);
              },
              child: Text("إضافة",
                  style: TextStyle(color: Colors.white))),
        ],
      ),
    );
  }

  Widget _buildChipList({
    required String title,
    required List<String> items,
    required Color color,
    required String addLabel,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title,
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 14)),
            TextButton.icon(
              onPressed: () => _showAddDialog(addLabel, items),
              icon: Icon(Icons.add, size: 16, color: color),
              label: Text("إضافة",
                  style: TextStyle(color: color, fontSize: 12)),
            ),
          ],
        ),
        if (items.isEmpty)
          Text("لا يوجد",
              style: TextStyle(color: Colors.grey, fontSize: 12))
        else
          Wrap(
            spacing: 8,
            children: items.map((item) => Chip(
              label: Text(item, style: TextStyle(fontSize: 12)),
              backgroundColor: color.withOpacity(0.1),
              deleteIcon: Icon(Icons.close, size: 14),
              onDeleted: () => setState(() => items.remove(item)),
            )).toList(),
          ),
        Divider(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return BlocConsumer<MedicalProfileCubit, MedicalProfileState>(
      listener: (context, state) {
        if (state is MedicalProfileLoading && _dataLoaded) {
          DialogUtils.showLoading(
            context: context,
            message: "جاري حفظ الملف الطبي...",
          );
        }
        if (state is MedicalProfileSuccess && !_dataLoaded) {
          // جيب البيانات الموجودة وحطها في الـ fields
          _populateData(state.profile);
        }
        if (state is MedicalProfileSaved) {
          DialogUtils.hideLoading(context);
          DialogUtils.showMessage(
            context: context,
            message: "✅ تم حفظ الملف الطبي بنجاح",
            title: "تم",
            posActionName: "حسناً",
            posAction: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacementNamed(
                    context, PatientHomeScreen.route);
              }
            },
          );
        }
        if (state is MedicalProfileError && !_dataLoaded) {
          // مفيش بيانات موجودة - هيملأ من أول
          _dataLoaded = true;
        }
        if (state is MedicalProfileError && _dataLoaded) {
          DialogUtils.hideLoading(context);
          DialogUtils.showMessage(
            context: context,
            message: state.message,
            title: "خطأ",
            posActionName: "حسناً",
          );
        }
      },
      builder: (context, state) {
        return SafeArea(
          child: Scaffold(
            backgroundColor: Colors.grey.shade100,
            appBar: AppBar(
              backgroundColor: AppColors.greenColor,
              iconTheme: IconThemeData(color: Colors.white),
              centerTitle: true,
              title: Column(
                children: [
                  Text(
                      _isEditMode ? "تعديل الملف الطبي" : "الملف الطبي",
                      style: AppStyles.semi20white),
                  Text("Medical Profile", style: AppStyles.w800white),
                ],
              ),
              // actions: [
              //   if (!_isEditMode)
              //     TextButton(
              //       onPressed: () => Navigator.pushReplacementNamed(
              //           context, PatientHomeScreen.route),
              //       child: Text("تخطي",
              //           style: TextStyle(color: Colors.white70)),
              //     ),
              // ],
            ),
            body: state is MedicalProfileLoading && !_dataLoaded
                ? Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Basic Info Card
                  _buildCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionTitle("البيانات الأساسية",
                            Icons.person_outline, AppColors.greenColor),

                        // Gender
                        Text("الجنس",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            )),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            _buildGenderCard('male', 'ذكر', Icons.male),
                            SizedBox(width: 12),
                            _buildGenderCard('female', 'أنثى', Icons.female),
                          ],
                        ),

                        SizedBox(height: 16),

                        // Blood Type
                        Text("فصيلة الدم",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            )),
                        SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: bloodTypes.map((type) => ChoiceChip(
                            label: Text(type),
                            selected: selectedBloodType == type,
                            selectedColor: AppColors.greenColor,
                            labelStyle: TextStyle(
                                color: selectedBloodType == type
                                    ? Colors.white : Colors.black),
                            onSelected: (selected) {
                              if (selected) {
                                setState(() => selectedBloodType = type);
                              }
                            },
                          )).toList(),
                        ),

                        SizedBox(height: 16),

                        Row(
                          children: [
                            Expanded(
                              child: CustomTextField(
                                controller: heightController,
                                labelText: "الطول (cm)",
                                hintText: "175",
                                keyboardType: TextInputType.number,
                                prefixIcon: Icon(Icons.height,
                                    color: AppColors.greyColor),
                                labelStyle: TextStyle(
                                    color: AppColors.greyColor),
                              ),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: CustomTextField(
                                controller: weightController,
                                labelText: "الوزن (kg)",
                                hintText: "70",
                                keyboardType: TextInputType.number,
                                prefixIcon: Icon(
                                    Icons.monitor_weight_outlined,
                                    color: AppColors.greyColor),
                                labelStyle: TextStyle(
                                    color: AppColors.greyColor),
                              ),
                            ),
                          ],
                        ),

                        SizedBox(height: 16),

                        CustomTextField(
                          controller: emergencyController,
                          labelText: "هاتف الطوارئ",
                          hintText: "01012345678",
                          keyboardType: TextInputType.phone,
                          prefixIcon: Icon(Icons.emergency_outlined,
                              color: Colors.red),
                          labelStyle: TextStyle(
                              color: AppColors.greyColor),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 16),

                  // Medical Info Card
                  _buildCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionTitle("البيانات الطبية",
                            Icons.medical_information_outlined,
                            Colors.red),

                        _buildChipList(
                          title: "الأمراض المزمنة",
                          items: chronicDiseases,
                          color: Colors.red,
                          addLabel: "مرض مزمن",
                        ),
                        _buildChipList(
                          title: "الحساسية من الأدوية ⚠️",
                          items: drugAllergies,
                          color: Colors.orange,
                          addLabel: "حساسية",
                        ),
                        _buildChipList(
                          title: "العمليات الجراحية",
                          items: surgeries,
                          color: Colors.purple,
                          addLabel: "عملية",
                        ),
                        _buildChipList(
                          title: "الأدوية الدائمة",
                          items: permanentMeds,
                          color: AppColors.greenColor,
                          addLabel: "دواء دائم",
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 24),

                  CustomElevatedButton(
                    colorborder: AppColors.whiteColor,
                    text: _isEditMode
                        ? "حفظ التعديلات"
                        : "حفظ الملف الطبي",
                    backgroundColor: AppColors.greenColor,
                    onbuttonClicked: () {
                      final uid =
                          FirebaseAuth.instance.currentUser!.uid;
                      final profile = MedicalProfileModel(
                        patientId: uid,
                        gender: selectedGender,
                        bloodType: selectedBloodType,
                        height: double.tryParse(
                            heightController.text) ?? 0,
                        weight: double.tryParse(
                            weightController.text) ?? 0,
                        emergencyPhone: emergencyController.text,
                        chronicDiseases: chronicDiseases,
                        drugAllergies: drugAllergies,
                        surgeries: surgeries,
                        permanentMeds: permanentMeds,
                      );

                      if (_isEditMode) {
                        context.read<MedicalProfileCubit>()
                            .updateMedicalProfile(profile);
                      } else {
                        context.read<MedicalProfileCubit>()
                            .saveMedicalProfile(profile);
                      }
                    },
                  ),

                  SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGenderCard(String value, String label, IconData icon) {
    bool isSelected = selectedGender == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedGender = value),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.greenColor : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: isSelected
                    ? AppColors.greenColor : Colors.grey.shade300),
          ),
          child: Column(
            children: [
              Icon(icon,
                  color: isSelected ? Colors.white : Colors.grey, size: 28),
              SizedBox(height: 4),
              Text(label,
                  style: TextStyle(
                      color: isSelected ? Colors.white : Colors.grey,
                      fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }

  Widget _buildSectionTitle(String title, IconData icon, Color color) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          SizedBox(width: 8),
          Text(title,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16, color: color)),
        ],
      ),
    );
  }
}