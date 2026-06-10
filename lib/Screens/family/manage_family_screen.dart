// lib/Screens/family/manage_family_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';


import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/family_cupit.dart';
import 'package:shafy/features/view_model/family_member_model.dart';

import '../../utils/Colors.dart';
import '../../utils/app_Styles.dart';
import '../../utils/dialog_utils.dart';

class ManageFamilyScreen extends StatefulWidget {
  static const String route = "ManageFamilyScreen";
  const ManageFamilyScreen({super.key});

  @override
  State<ManageFamilyScreen> createState() => _ManageFamilyScreenState();
}

class _ManageFamilyScreenState extends State<ManageFamilyScreen> {
  @override
  void initState() {
    super.initState();
    context.read<FamilyCubit>().getFamilyMembers();
  }

  final relations = {
    'son': 'ابن',
    'daughter': 'ابنة',
    'wife': 'زوجة',
    'husband': 'زوج',
    'mother': 'أم',
    'father': 'أب',
    'brother': 'أخ',
    'sister': 'أخت',
  };

  final bloodTypes = [
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'
  ];

  void _showAddMemberSheet() {
    final nameController = TextEditingController();
    String selectedRelation = 'son';
    String selectedGender = 'male';
    String selectedBloodType = 'A+';
    DateTime? selectedBirthDate;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16, right: 16, top: 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                SizedBox(height: 16),
                Text("إضافة فرد من الأسرة",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    )),
                SizedBox(height: 16),

                // Name
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: "الاسم",
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                SizedBox(height: 12),

                // Relation
                DropdownButtonFormField<String>(
                  value: selectedRelation,
                  decoration: InputDecoration(
                    labelText: "العلاقة",
                    prefixIcon: Icon(Icons.family_restroom),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  items: relations.entries.map((e) =>
                      DropdownMenuItem(
                        value: e.key,
                        child: Text(e.value),
                      )).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => selectedRelation = val);
                    }
                  },
                ),
                SizedBox(height: 12),

                // Gender
                Text("الجنس",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    )),
                SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(
                                () => selectedGender = 'male'),
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: selectedGender == 'male'
                                ? AppColors.greenColor
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selectedGender == 'male'
                                  ? AppColors.greenColor
                                  : Colors.grey.shade300,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(Icons.male,
                                  color: selectedGender == 'male'
                                      ? Colors.white : Colors.grey),
                              Text("ذكر",
                                  style: TextStyle(
                                    color: selectedGender == 'male'
                                        ? Colors.white : Colors.grey,
                                  )),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(
                                () => selectedGender = 'female'),
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: selectedGender == 'female'
                                ? AppColors.greenColor
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selectedGender == 'female'
                                  ? AppColors.greenColor
                                  : Colors.grey.shade300,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(Icons.female,
                                  color: selectedGender == 'female'
                                      ? Colors.white : Colors.grey),
                              Text("أنثى",
                                  style: TextStyle(
                                    color: selectedGender == 'female'
                                        ? Colors.white : Colors.grey,
                                  )),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),

                // Blood Type
                DropdownButtonFormField<String>(
                  value: selectedBloodType,
                  decoration: InputDecoration(
                    labelText: "فصيلة الدم",
                    prefixIcon: Icon(Icons.water_drop_outlined,
                        color: Colors.red),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  items: bloodTypes.map((type) =>
                      DropdownMenuItem(
                        value: type,
                        child: Text(type),
                      )).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => selectedBloodType = val);
                    }
                  },
                ),
                SizedBox(height: 12),

                // Birth Date
                GestureDetector(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: DateTime(2010),
                      firstDate: DateTime(1940),
                      lastDate: DateTime.now(),
                    );
                    if (date != null) {
                      setState(() => selectedBirthDate = date);
                    }
                  },
                  child: Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.cake_outlined,
                            color: AppColors.greyColor),
                        SizedBox(width: 12),
                        Text(
                            selectedBirthDate == null
                                ? "تاريخ الميلاد"
                                : "${selectedBirthDate!.day}/${selectedBirthDate!.month}/${selectedBirthDate!.year}",
                            style: TextStyle(
                              color: selectedBirthDate == null
                                  ? Colors.grey : Colors.black,
                            )),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.greenColor,
                      padding: EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      if (nameController.text.isEmpty ||
                          selectedBirthDate == null) {
                        DialogUtils.showMessage(
                          context: context,
                          message: "من فضلك ادخل كل البيانات",
                          title: "خطأ",
                          posActionName: "حسناً",
                        );
                        return;
                      }

                      final member = FamilyMemberModel(
                        id: '',
                        name: nameController.text.trim(),
                        relation: selectedRelation,
                        birthDate: selectedBirthDate!,
                        gender: selectedGender,
                        bloodType: selectedBloodType,
                      );

                      context.read<FamilyCubit>().addFamilyMember(member);
                      Navigator.pop(context);
                    },
                    child: Text("إضافة",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        )),
                  ),
                ),
                SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: AppColors.greenColor,
          iconTheme: IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Column(
            children: [
              Text("Family Management", style: AppStyles.semi20white),
              Text("إدارة الأسرة", style: AppStyles.w800white),
            ],
          ),
          actions: [
            IconButton(
              onPressed: _showAddMemberSheet,
              icon: Icon(Icons.add, color: Colors.white),
            ),
          ],
        ),
        body: BlocBuilder<FamilyCubit, FamilyState>(
          builder: (context, state) {
            if (state is FamilyLoading) {
              return Center(child: CircularProgressIndicator());
            }

            if (state is FamilySuccess) {
              if (state.members.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.family_restroom,
                          size: 80, color: Colors.grey.shade300),
                      SizedBox(height: 16),
                      Text("لا يوجد أفراد أسرة",
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 16,
                          )),
                      SizedBox(height: 8),
                      Text("اضغط + لإضافة فرد",
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: EdgeInsets.all(16),
                itemCount: state.members.length,
                itemBuilder: (context, index) {
                  final member = state.members[index];
                  return _buildMemberCard(member);
                },
              );
            }

            return SizedBox();
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.greenColor,
          onPressed: _showAddMemberSheet,
          icon: Icon(Icons.add, color: Colors.white),
          label: Text("إضافة فرد",
              style: TextStyle(color: Colors.white)),
        ),
      ),
    );
  }

  Widget _buildMemberCard(FamilyMemberModel member) {
    final relationText = {
      'son': 'ابن',
      'daughter': 'ابنة',
      'wife': 'زوجة',
      'husband': 'زوج',
      'mother': 'أم',
      'father': 'أب',
      'brother': 'أخ',
      'sister': 'أخت',
    }[member.relation] ?? member.relation;

    final icon = member.gender == 'male'
        ? Icons.boy : Icons.girl;
    final color = member.gender == 'male'
        ? AppColors.blueColor : Colors.pink;

    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: color.withOpacity(0.1),
            child: Icon(icon, color: color, size: 30),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.name,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    )),
                SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.greenColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(relationText,
                          style: TextStyle(
                            color: AppColors.greenColor,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          )),
                    ),
                    SizedBox(width: 8),
                    Text("${member.age} سنة",
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        )),
                    SizedBox(width: 8),
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(member.bloodType,
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          )),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              DialogUtils.showDeleteConfirm(
                context: context,
                message: "هل تريد حذف ${member.name} من الأسرة؟",
                onConfirm: () {
                  context.read<FamilyCubit>()
                      .deleteFamilyMember(member.id);
                },
              );
            },
            icon: Icon(Icons.delete_outline, color: Colors.red),
          ),
        ],
      ),
    );
  }
}