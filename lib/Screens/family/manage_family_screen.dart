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

  void _showAddMemberSheet({FamilyMemberModel? existingMember}) {
    final nameController = TextEditingController(
        text: existingMember?.name ?? '');
    String selectedRelation = existingMember?.relation ?? 'son';
    String selectedGender = existingMember?.gender ?? 'male';
    String selectedBloodType = existingMember?.bloodType ?? 'A+';
    DateTime? selectedBirthDate = existingMember?.birthDate;
    List<String> chronicDiseases =
    List.from(existingMember?.chronicDiseases ?? []);
    List<String> drugAllergies =
    List.from(existingMember?.drugAllergies ?? []);
    List<String> permanentMeds =
    List.from(existingMember?.permanentMeds ?? []);
    final addItemController = TextEditingController();

    void showAddItemDialog(
        StateSetter setState,
        String title,
        List<String> list,
        ) {
      addItemController.clear();
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text("إضافة $title"),
          content: TextField(
            controller: addItemController,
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
                  if (addItemController.text.isNotEmpty) {
                    setState(() =>
                        list.add(addItemController.text.trim()));
                  }
                  Navigator.pop(context);
                },
                child: Text("إضافة",
                    style: TextStyle(color: Colors.white))),
          ],
        ),
      );
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: 16, right: 16, top: 16,
            ),
            child: ListView(
              controller: scrollController,
              children: [
                // Handle
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                SizedBox(height: 16),

                Text(
                    existingMember != null
                        ? "تعديل بيانات ${existingMember.name}"
                        : "إضافة فرد من الأسرة",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    )),
                SizedBox(height: 16),

                // ── البيانات الأساسية ──
                _sectionTitle("البيانات الأساسية",
                    Icons.person_outline, AppColors.greenColor),

                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: "الاسم الكامل",
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                SizedBox(height: 12),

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
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () =>
                            setState(() => selectedGender = 'male'),
                        child: _genderCard('male', 'ذكر',
                            Icons.male, selectedGender),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () =>
                            setState(() => selectedGender = 'female'),
                        child: _genderCard('female', 'أنثى',
                            Icons.female, selectedGender),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),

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

                GestureDetector(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedBirthDate ?? DateTime(2010),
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
                Divider(),

                // ── البيانات الطبية ──
                _sectionTitle("البيانات الطبية",
                    Icons.medical_information_outlined, Colors.red),

                _chipListSection(
                  context: context,
                  title: "الأمراض المزمنة",
                  items: chronicDiseases,
                  color: Colors.red,
                  onAdd: () => showAddItemDialog(
                      setState, "مرض مزمن", chronicDiseases),
                  onRemove: (item) =>
                      setState(() => chronicDiseases.remove(item)),
                ),

                _chipListSection(
                  context: context,
                  title: "الحساسية من الأدوية ⚠️",
                  items: drugAllergies,
                  color: Colors.orange,
                  onAdd: () => showAddItemDialog(
                      setState, "حساسية", drugAllergies),
                  onRemove: (item) =>
                      setState(() => drugAllergies.remove(item)),
                ),

                _chipListSection(
                  context: context,
                  title: "الأدوية الدائمة",
                  items: permanentMeds,
                  color: AppColors.greenColor,
                  onAdd: () => showAddItemDialog(
                      setState, "دواء دائم", permanentMeds),
                  onRemove: (item) =>
                      setState(() => permanentMeds.remove(item)),
                ),

                SizedBox(height: 20),

                ElevatedButton(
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
                        message: "من فضلك ادخل الاسم وتاريخ الميلاد",
                        title: "خطأ",
                        posActionName: "حسناً",
                      );
                      return;
                    }

                    final member = FamilyMemberModel(
                      id: existingMember?.id ?? '',
                      name: nameController.text.trim(),
                      relation: selectedRelation,
                      birthDate: selectedBirthDate!,
                      gender: selectedGender,
                      bloodType: selectedBloodType,
                      chronicDiseases: chronicDiseases,
                      drugAllergies: drugAllergies,
                      permanentMeds: permanentMeds,
                    );

                    if (existingMember != null) {
                      context.read<FamilyCubit>()
                          .updateFamilyMember(member);
                    } else {
                      context.read<FamilyCubit>()
                          .addFamilyMember(member);
                    }
                    Navigator.pop(context);
                  },
                  child: Text(
                      existingMember != null ? "حفظ التعديلات" : "إضافة",
                      style: TextStyle(
                          color: Colors.white, fontSize: 16)),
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
          heroTag: "family_fab", // ← ضيف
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
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: (member.gender == 'male'
                    ? AppColors.blueColor : Colors.pink).withOpacity(0.1),
                child: Icon(
                  member.gender == 'male' ? Icons.boy : Icons.girl,
                  color: member.gender == 'male'
                      ? AppColors.blueColor : Colors.pink,
                  size: 30,
                ),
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
                        _badge(relations[member.relation] ?? '',
                            AppColors.greenColor),
                        SizedBox(width: 6),
                        Text("${member.age} ",
                            style: TextStyle(
                                color: Colors.grey, fontSize: 12)),
                        SizedBox(width: 6),
                        _badge(member.bloodType, Colors.red),
                      ],
                    ),
                  ],
                ),
              ),
              // Edit + Delete

              Row(
                children: [
                  IconButton(
                    onPressed: () =>
                        _showAddMemberSheet(existingMember: member),
                    icon: Icon(Icons.edit_outlined,
                        color: AppColors.blueColor),
                  ),
                  IconButton(
                    onPressed: () {
                      DialogUtils.showDeleteConfirm(
                        context: context,
                        message: "هل تريد حذف ${member.name}؟",
                        onConfirm: () => context.read<FamilyCubit>()
                            .deleteFamilyMember(member.id),
                      );
                    },
                    icon: Icon(Icons.delete_outline, color: Colors.red),
                  ),
                ],
              ),
            ],
          ),

          // Medical Summary
          if (member.chronicDiseases.isNotEmpty ||
              member.drugAllergies.isNotEmpty ||
              member.permanentMeds.isNotEmpty) ...[
            Divider(height: 16),
            if (member.chronicDiseases.isNotEmpty)
              _medicalRow("أمراض مزمنة",
                  member.chronicDiseases, Colors.red),
            if (member.drugAllergies.isNotEmpty)
              _medicalRow("حساسية ⚠️",
                  member.drugAllergies, Colors.orange),
            if (member.permanentMeds.isNotEmpty)
              _medicalRow("أدوية دائمة",
                  member.permanentMeds, AppColors.greenColor),
          ],
        ],
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text,
          style: TextStyle(
            color: color, fontSize: 11,
            fontWeight: FontWeight.bold,
          )),
    );
  }

  Widget _medicalRow(String label, List<String> items, Color color) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("$label: ",
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              )),
          Expanded(
            child: Text(items.join(' • '),
                style: TextStyle(
                    color: Colors.grey, fontSize: 11)),
          ),
        ],
      ),
    );
  }
  Widget _sectionTitle(String title, IconData icon, Color color) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12, top: 8),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          SizedBox(width: 6),
          Text(title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: color,
              )),
        ],
      ),
    );
  }

  Widget _genderCard(String value, String label,
      IconData icon, String selected) {
    bool isSelected = selected == value;
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.greenColor : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isSelected ? AppColors.greenColor : Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Icon(icon,
              color: isSelected ? Colors.white : Colors.grey),
          Text(label,
              style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey)),
        ],
      ),
    );
  }

  Widget _chipListSection({
    required BuildContext context,
    required String title,
    required List<String> items,
    required Color color,
    required VoidCallback onAdd,
    required Function(String) onRemove,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title,
                style: TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 13)),
            TextButton.icon(
              onPressed: onAdd,
              icon: Icon(Icons.add, size: 14, color: color),
              label: Text("إضافة",
                  style: TextStyle(color: color, fontSize: 11)),
            ),
          ],
        ),
        if (items.isEmpty)
          Text("لا يوجد",
              style: TextStyle(color: Colors.grey, fontSize: 12))
        else
          Wrap(
            spacing: 6,
            children: items.map((item) => Chip(
              label: Text(item,
                  style: TextStyle(fontSize: 11)),
              backgroundColor: color.withOpacity(0.1),
              deleteIcon: Icon(Icons.close, size: 12),
              onDeleted: () => onRemove(item),
            )).toList(),
          ),
        Divider(height: 16),
      ],
    );
  }
  void deleteuser(){



  }
}