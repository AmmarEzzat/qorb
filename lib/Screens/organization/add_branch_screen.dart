// lib/Screens/organization/add_branch_screen.dart

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/organization/view_model/organization_state.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/dialog_utils.dart';
import 'package:shafy/widget/custom_text_field.dart';
import 'package:shafy/widget/custom_elevated_button.dart';

class AddBranchScreen extends StatefulWidget {
  static const String route = "AddBranchScreen";
  const AddBranchScreen({super.key});

  @override
  State<AddBranchScreen> createState() => _AddBranchScreenState();
}

class _AddBranchScreenState extends State<AddBranchScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'AddBranchScreen',
      screenClass: 'AddBranchScreen',
    );
  }

  final nameController = TextEditingController();
  final addressController = TextEditingController();
  bool _isNavigating = false; // ✅ لمنع اللودينج المتكرر

  @override
  void dispose() {
    nameController.dispose();
    addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final organizationId = ModalRoute.of(context)!.settings.arguments as String;

    return BlocListener<OrganizationCubit, OrganizationState>(
      listenWhen: (previous, current) {
        if (_isNavigating) return false;
        return true;
      },
      listener: (context, state) {
        if (state is OrganizationLoading) {
          DialogUtils.showLoading(context: context, message: "جاري الحفظ...");
          return;
        }

        // إغلاق اللودينج في حال النجاح أو الخطأ
        DialogUtils.hideLoading(context);

        if (state is OrganizationActionSuccess) {
          _isNavigating = true;
          Navigator.pop(context);
        } else if (state is OrganizationError) {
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
          appBar: AppBar(
            backgroundColor: AppColors.blueColor,
            iconTheme: const IconThemeData(color: Colors.white),
            centerTitle: true,
            title: Text("إضافة فرع", style: AppStyles.semi20white),
          ),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSpacing.hXX,
                CustomTextField(
                  borderColor: AppColors.greyColor,
                  controller: nameController,
                  keyboardType: TextInputType.text,
                  hintText: "مثال: فرع المعادي",
                  labelText: "اسم الفرع",
                  prefixIcon: const Icon(Icons.store_outlined, color: AppColors.greyColor),
                  labelStyle: const TextStyle(color: AppColors.greyColor),
                ),
                AppSpacing.hMD,
                CustomTextField(
                  borderColor: AppColors.greyColor,
                  controller: addressController,
                  keyboardType: TextInputType.streetAddress,
                  hintText: "العنوان بالتفصيل",
                  labelText: "العنوان",
                  prefixIcon: const Icon(Icons.location_on_outlined, color: AppColors.greyColor),
                  labelStyle: const TextStyle(color: AppColors.greyColor),
                ),
                AppSpacing.hXX,
                CustomElevatedButton(
                  colorborder: AppColors.whiteColor,
                  text: "حفظ الفرع",
                  backgroundColor: AppColors.blueColor,
                  onbuttonClicked: () {
                    if (nameController.text.trim().isEmpty ||
                        addressController.text.trim().isEmpty) {
                      DialogUtils.showMessage(
                        context: context,
                        message: "من فضلك ادخل كل البيانات",
                        title: "تنبيه",
                        posActionName: "حسناً",
                      );
                      return;
                    }
                    context.read<OrganizationCubit>().addBranch(
                      organizationId: organizationId,
                      name: nameController.text.trim(),
                      address: addressController.text.trim(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}