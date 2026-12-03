// lib/Screens/family/manage_family_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';


import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/family_cupit.dart';
import 'package:shafy/features/view_model/family_member_model.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';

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
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'ManageFamilyScreen',
      screenClass: 'ManageFamilyScreen',
    );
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
            keyboardType: TextInputType.text,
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
              top: Radius.circular(AppSizes.radiusXXL))),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: AppSizes.spaceLG, right: AppSizes.spaceLG, top: AppSizes.spaceLG,
            ),
            child: ListView(
              controller: scrollController,
              children: [
                // Handle
                Center(
                  child: Container(
                    width: AppSizes.avatarMD, height: AppSizes.spaceXS,
                    decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
                  ),
                ),
                AppSpacing.hLG,

                Text(
                    existingMember != null
                        ? "تعديل بيانات ${existingMember.name}"
                        : "إضافة فرد من الأسرة",
                    style: TextStyle(
                      fontSize: AppSizes.xl,
                      fontWeight: FontWeight.bold,
                    )),
                AppSpacing.hLG,

                // ── البيانات الأساسية ──
                _sectionTitle("البيانات الأساسية",
                    Icons.person_outline, AppColors.greenColor),

                TextField(
                  controller: nameController,
                  keyboardType: TextInputType.name,
                  decoration: InputDecoration(
                    labelText: "الاسم الكامل",
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                  ),
                ),
                AppSpacing.hMD,

                DropdownButtonFormField<String>(
                  value: selectedRelation,
                  decoration: InputDecoration(
                    labelText: "العلاقة",
                    prefixIcon: Icon(Icons.family_restroom),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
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
                AppSpacing.hMD,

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
                    AppSpacing.wMD,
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
                AppSpacing.hMD,

                DropdownButtonFormField<String>(
                  value: selectedBloodType,
                  decoration: InputDecoration(
                    labelText: "فصيلة الدم",
                    prefixIcon: Icon(Icons.water_drop_outlined,
                        color: Colors.red),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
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
                AppSpacing.hMD,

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
                    padding: AppSpacing.cardPadding,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.cake_outlined,
                            color: AppColors.greyColor, size: AppSizes.iconSM),
                        AppSpacing.wMD,
                        Text(
                            selectedBirthDate == null
                                ? "تاريخ الميلاد"
                                : "${selectedBirthDate!.day}/${selectedBirthDate!.month}/${selectedBirthDate!.year}",
                            style: TextStyle(
                              color: selectedBirthDate == null
                                  ? Colors.grey : Colors.black,
                              fontSize: AppSizes.md,
                            )),
                      ],
                    ),
                  ),
                ),

                AppSpacing.hXL,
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

                AppSpacing.hXL,

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.greenColor,
                    padding: EdgeInsets.symmetric(vertical: AppSizes.spaceLG),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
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
                      AppSpacing.hLG,
                      Text("لا يوجد أفراد أسرة",
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: AppSizes.lg,
                          )),
                      AppSpacing.hSM,
                      Text("اضغط + لإضافة فرد",
                          style: TextStyle(color: Colors.grey, fontSize: AppSizes.md)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: AppSpacing.cardPadding,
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
      margin: AppSpacing.cardMarginBottom,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: AppSizes.avatarSM,
                backgroundColor: (member.gender == 'male'
                    ? AppColors.blueColor : Colors.pink).withOpacity(0.1),
                child: Icon(
                  member.gender == 'male' ? Icons.boy : Icons.girl,
                  color: member.gender == 'male'
                      ? AppColors.blueColor : Colors.pink,
                  size: AppSizes.iconLG,
                ),
              ),
              AppSpacing.wMD,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(member.name,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: AppSizes.lg,
                        )),
                    AppSpacing.hXS,
                    Row(
                      children: [
                        _badge(relations[member.relation] ?? '',
                            AppColors.greenColor),
                        AppSpacing.wXS,
                        Text("${member.age} ",
                            style: TextStyle(
                                color: Colors.grey, fontSize: AppSizes.sm)),
                        AppSpacing.wXS,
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
                        color: AppColors.blueColor, size: AppSizes.iconMD),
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
                    icon: Icon(Icons.delete_outline, color: Colors.red, size: AppSizes.iconMD),
                  ),
                ],
              ),
            ],
          ),

          // Medical Summary
          if (member.chronicDiseases.isNotEmpty ||
              member.drugAllergies.isNotEmpty ||
              member.permanentMeds.isNotEmpty) ...[
            Divider(height: AppSizes.spaceLG),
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
      padding: EdgeInsets.symmetric(horizontal: AppSizes.spaceSM, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusSM),
      ),
      child: Text(text,
          style: TextStyle(
            color: color, fontSize: AppSizes.xs,
            fontWeight: FontWeight.bold,
          )),
    );
  }

  Widget _medicalRow(String label, List<String> items, Color color) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppSizes.spaceXS),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("$label: ",
              style: TextStyle(
                color: color,
                fontSize: AppSizes.sm,
                fontWeight: FontWeight.bold,
              )),
          Expanded(
            child: Text(items.join(' • '),
                style: TextStyle(
                    color: Colors.grey, fontSize: AppSizes.sm)),
          ),
        ],
      ),
    );
  }
  Widget _sectionTitle(String title, IconData icon, Color color) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppSizes.spaceMD, top: AppSizes.spaceSM),
      child: Row(
        children: [
          Icon(icon, color: color, size: AppSizes.iconSM),
          AppSpacing.wXS,
          Text(title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: AppSizes.md,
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
      padding: EdgeInsets.symmetric(vertical: AppSizes.spaceMD),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.greenColor : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(AppSizes.radiusMD),
        border: Border.all(
            color: isSelected ? AppColors.greenColor : Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Icon(icon,
              color: isSelected ? Colors.white : Colors.grey, size: AppSizes.iconMD),
          Text(label,
              style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey, fontSize: AppSizes.md)),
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
                    fontWeight: FontWeight.w600, fontSize: AppSizes.md)),
            TextButton.icon(
              onPressed: onAdd,
              icon: Icon(Icons.add, size: AppSizes.sm, color: color),
              label: Text("إضافة",
                  style: TextStyle(color: color, fontSize: AppSizes.xs)),
            ),
          ],
        ),
        if (items.isEmpty)
          Text("لا يوجد",
              style: TextStyle(color: Colors.grey, fontSize: AppSizes.sm))
        else
          Wrap(
            spacing: 6,
            children: items.map((item) => Chip(
              label: Text(item,
                  style: TextStyle(fontSize: AppSizes.xs)),
              backgroundColor: color.withOpacity(0.1),
              deleteIcon: Icon(Icons.close, size: AppSizes.xs),
              onDeleted: () => onRemove(item),
            )).toList(),
          ),
        Divider(height: AppSizes.spaceLG),
      ],
    );
  }
  void deleteuser(){



  }
}