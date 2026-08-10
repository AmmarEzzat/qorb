
import 'package:flutter/material.dart';
import 'package:shafy/Screens/medical_profile/doctor_view_patient_profile.dart';
import 'package:shafy/features/view_model/family_member_model.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';

class FamilyMemberProfileSheet extends StatelessWidget {
  final FamilyMemberModel member;
  const FamilyMemberProfileSheet({required this.member});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppSizes.spaceXL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: AppSizes.avatarMD, height: AppSizes.spaceXS,
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
            ),
          ),
          AppSpacing.hLG,
          Row(
            children: [
              CircleAvatar(
                radius: AppSizes.avatarSM,
                backgroundColor:
                AppColors.blueColor.withOpacity(0.1),
                child: Icon(
                    member.gender == 'male'
                        ? Icons.boy : Icons.girl,
                    color: AppColors.blueColor, size: AppSizes.iconXL),
              ),
              AppSpacing.wMD,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(member.name,
                      style: TextStyle(
                          fontSize: AppSizes.xl,
                          fontWeight: FontWeight.bold)),
                  Text("${member.age}  • ${member.bloodType}",
                      style: TextStyle(color: Colors.grey, fontSize: AppSizes.md)),
                ],
              ),
            ],
          ),
          Divider(height: AppSizes.spaceXX),
          if (member.chronicDiseases.isNotEmpty)
            _section("أمراض مزمنة",
                member.chronicDiseases, Colors.red),
          if (member.drugAllergies.isNotEmpty)
            _section("حساسية ⚠️",
                member.drugAllergies, Colors.orange),
          if (member.permanentMeds.isNotEmpty)
            _section("أدوية دائمة",
                member.permanentMeds, AppColors.greenColor),
          if (member.chronicDiseases.isEmpty &&
              member.drugAllergies.isEmpty &&
              member.permanentMeds.isEmpty)
            Center(
                child: Text("لا توجد بيانات طبية",
                    style: TextStyle(color: Colors.grey, fontSize: AppSizes.md))),
          AppSpacing.hLG,
        ],
      ),
    );
  }

  Widget _section(String title, List<String> items, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: TextStyle(
                fontWeight: FontWeight.bold,
                color: color, fontSize: AppSizes.md)),
        AppSpacing.hSM,
        Wrap(
          spacing: AppSizes.spaceSM, runSpacing: 6,
          children: items.map((item) => Chip(
            label: Text(item, style: TextStyle(fontSize: AppSizes.sm)),
            backgroundColor: color.withOpacity(0.1),
          )).toList(),
        ),
        Divider(height: AppSizes.spaceLG),
      ],
    );
  }
  void _viewSelectedProfile(
      BuildContext context,
      UserModel? patient,
      String? selectedMemberId,
      FamilyMemberModel? selectedMember) {
    if (selectedMemberId == null) {
      // ملف المريض نفسه
      Navigator.pushNamed(
        context,
        DoctorViewPatientProfileScreen.route,
        arguments: patient?.uid,
      );
    } else {
      // ملف الفرد - بيانات من الـ FamilyMemberModel
      showModalBottomSheet(
        context: context,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppSizes.radiusXXL))),
        builder: (_) => FamilyMemberProfileSheet(
            member: selectedMember!),
      );
    }
  }
}