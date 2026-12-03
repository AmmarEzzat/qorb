// lib/Screens/organization/add_clinic_screen.dart
//
// إضافة أو تعديل عيادة (تخصص) داخل فرع.

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/organization/model/organization_model.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/organization/view_model/organization_state.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/dialog_utils.dart';
import 'package:shafy/widget/speialization_picker.dart';
import 'package:shafy/widget/custom_text_field.dart';
import 'package:shafy/widget/custom_elevated_button.dart';

class AddClinicScreen extends StatefulWidget {
  static const String route = "AddClinicScreen";
  const AddClinicScreen({super.key});

  @override
  State<AddClinicScreen> createState() => _AddClinicScreenState();
}

class _AddClinicScreenState extends State<AddClinicScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'AddClinicScreen',
      screenClass: 'AddClinicScreen',
    );
  }

  final specialtyController = TextEditingController();
  final serviceNameController = TextEditingController();
  final servicePriceController = TextEditingController();

  List<ClinicServiceModel> _services = [];
  ClinicModel? _editClinic;
  bool _isInit = false;
  bool _isNavigating = false; // ✅ لمنع اللودينج المتكرر

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInit) {
      final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
      if (args['clinic'] != null) {
        _editClinic = args['clinic'] as ClinicModel;
        specialtyController.text = _editClinic!.specialtyName;
        _services = List.from(_editClinic!.services);
      }
      _isInit = true;
    }
  }

  @override
  void dispose() {
    specialtyController.dispose();
    serviceNameController.dispose();
    servicePriceController.dispose();
    super.dispose();
  }

  void _addServiceToList() {
    final name = serviceNameController.text.trim();
    final price = double.tryParse(servicePriceController.text.trim());
    if (name.isEmpty || price == null) {
      DialogUtils.showMessage(
        context: context,
        message: "ادخل اسم الخدمة وسعر صحيح",
        title: "تنبيه",
        posActionName: "حسناً",
      );
      return;
    }
    setState(() {
      _services.add(ClinicServiceModel(name: name, price: price));
      serviceNameController.clear();
      servicePriceController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    final isEditing = _editClinic != null;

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
            title: Text(isEditing ? "تعديل العيادة" : "إضافة عيادة", style: AppStyles.semi20white),
          ),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSpacing.hXX,
                CustomTextField(
                  borderColor: AppColors.greyColor,
                  controller: specialtyController,
                  hintText: "مثال: عيادة الباطنة",
                  labelText: "التخصص",
                  prefixIcon: const Icon(Icons.medical_services_outlined,
                      color: AppColors.greyColor),
                  suffixIcon: IconButton(
                    onPressed: () {
                      SpecializationPicker.show(
                        context,
                        specialtyController.text.trim().isEmpty
                            ? null
                            : specialtyController.text.trim(),
                        (val) {
                          setState(() => specialtyController.text = val);
                        },
                      );
                    },
                    icon: const Icon(Icons.search_rounded, color: AppColors.blueColor),
                  ),
                  labelStyle: const TextStyle(color: AppColors.greyColor),
                ),
                AppSpacing.hXL,
                Text("خدمات العيادة (اختياري)", style: AppStyles.semi16black),
                AppSpacing.hSM,
                Text(
                  "خدمات العيادة (تحاليل، أشعة، إلخ)، منفصلة عن سعر كشف الطبيب.",
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
                AppSpacing.hMD,
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: CustomTextField(
                        borderColor: AppColors.greyColor,
                        controller: serviceNameController,
                        hintText: "اسم الخدمة",
                        labelText: "الخدمة",
                        labelStyle: const TextStyle(color: AppColors.greyColor),
                      ),
                    ),
                    AppSpacing.wMD,
                    Expanded(
                      child: CustomTextField(
                        borderColor: AppColors.greyColor,
                        controller: servicePriceController,
                        hintText: "السعر",
                        labelText: "السعر",
                        keyboardType: TextInputType.number,
                        labelStyle: const TextStyle(color: AppColors.greyColor),
                      ),
                    ),
                    IconButton(
                      onPressed: _addServiceToList,
                      icon: Icon(Icons.add_circle, color: AppColors.blueColor, size: 32),
                    ),
                  ],
                ),
                AppSpacing.hMD,
                ..._services.asMap().entries.map((entry) {
                  final i = entry.key;
                  final s = entry.value;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.check_circle_outline, color: Colors.green),
                    title: Text(s.name),
                    subtitle: Text("${s.price.toStringAsFixed(0)} ج"),
                    trailing: IconButton(
                      icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                      onPressed: () => setState(() => _services.removeAt(i)),
                    ),
                  );
                }),
                AppSpacing.hXX,
                CustomElevatedButton(
                  colorborder: AppColors.whiteColor,
                  text: isEditing ? "تحديث البيانات" : "حفظ العيادة",
                  backgroundColor: AppColors.blueColor,
                  onbuttonClicked: () {
                    if (specialtyController.text.trim().isEmpty) {
                      DialogUtils.showMessage(
                        context: context,
                        message: "ادخل اسم التخصص",
                        title: "تنبيه",
                        posActionName: "حسناً",
                      );
                      return;
                    }
                    if (isEditing) {
                      context.read<OrganizationCubit>().updateClinic(
                        clinicId: _editClinic!.id,
                        specialtyName: specialtyController.text.trim(),
                        services: _services,
                      );
                    } else {
                      context.read<OrganizationCubit>().addClinic(
                        organizationId: args['organizationId'],
                        branchId: args['branchId'],
                        specialtyName: specialtyController.text.trim(),
                        services: _services,
                      );
                    }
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
