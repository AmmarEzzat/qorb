import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shafy/features/auth/login/login_screen.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/auth_state.dart';
import '../../../../utils/Colors.dart';
import '../../../../utils/app_Styles.dart';
import '../../../../utils/dialog_utils.dart';
import '../../../../widget/custom_elevated_button.dart';

class DoctorProfileScreen extends StatefulWidget {
  static const String route = "DoctorProfileScreen";
  const DoctorProfileScreen({super.key});

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  File? _localPhoto;
  final summaryController = TextEditingController();
  final addressController = TextEditingController();
  final priceController = TextEditingController();
  bool _editingSummary = false;
  bool _editingClinic = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthCubit>().currentUser;
    summaryController.text = user?.summary ?? '';
    addressController.text = user?.clinicAddress ?? '';
    priceController.text = user?.consultationPrice?.toStringAsFixed(0) ?? '';
  }

  @override
  void dispose() {
    summaryController.dispose();
    addressController.dispose();
    priceController.dispose();
    super.dispose();
  }


  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 500,
    );
    if (picked != null) {
      setState(() => _localPhoto = File(picked.path));
      if (context.mounted) {
        // ← نفس الاستدعاء، بس الـ Cubit بقى بيستخدم Cloudinary من جواه
        await context.read<AuthCubit>().uploadProfilePhoto(File(picked.path));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;

    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthError) {
          DialogUtils.showMessage(
            context: context,
            message: state.message,
            title: "خطأ",
            posActionName: "حسناً",
          );
        }
      },
      builder: (context, state) {
        final user = context.read<AuthCubit>().currentUser;
        final photoUrl = user?.photoUrl;

        return SafeArea(
          child: Scaffold(
            backgroundColor: Colors.grey.shade100,
            appBar: AppBar(
              backgroundColor: AppColors.blueColor,
              iconTheme: IconThemeData(color: Colors.white),
              centerTitle: true,
              title: Column(
                children: [
                  Text("Profile", style: AppStyles.semi20white),
                  Text("الملف الشخصي", style: AppStyles.w800white),
                ],
              ),
            ),
            body: state is AuthLoading
                ? Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    child: Column(
                      children: [
                        // Header
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(vertical: 24),
                          decoration: BoxDecoration(
                            color: AppColors.blueColor,
                            borderRadius: BorderRadius.only(
                              bottomLeft: Radius.circular(30),
                              bottomRight: Radius.circular(30),
                            ),
                          ),
                          child: Column(
                            children: [
                              // Photo
                              GestureDetector(
                                onTap: _pickPhoto,
                                child: Stack(
                                  children: [
                                    CircleAvatar(
                                      radius: 50,
                                      backgroundColor: Colors.white,
                                      backgroundImage: _localPhoto != null
                                          ? FileImage(_localPhoto!)
                                                as ImageProvider
                                          : photoUrl != null
                                          ? NetworkImage(photoUrl)
                                                as ImageProvider
                                          : null,
                                      child:
                                          _localPhoto == null &&
                                              photoUrl == null
                                          ? Icon(
                                              Icons.medical_services_outlined,
                                              color: AppColors.blueColor,
                                              size: 50,
                                            )
                                          : null,
                                    ),
                                    Positioned(
                                      bottom: 0,
                                      right: 0,
                                      child: Container(
                                        padding: EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: AppColors.blueColor,
                                            width: 2,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.camera_alt,
                                          color: AppColors.blueColor,
                                          size: 14,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(height: height * 0.015),
                              Text(
                                "Dr. ${user?.name ?? ''}",
                                style: AppStyles.semi20white,
                              ),
                              Text(
                                "د. ${user?.name ?? ''}",
                                style: AppStyles.w800white,
                              ),
                              SizedBox(height: height * 0.01),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  user?.specialization ?? '',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: height * 0.02),

                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            children: [
                              // Info Cards
                              _infoCard(
                                Icons.email_outlined,
                                "Email",
                                user?.email ?? '',
                              ),
                              _infoCard(
                                Icons.medical_services_outlined,
                                "Specialization",
                                user?.specialization ?? '',
                              ),
                              _infoCard(
                                Icons.badge_outlined,
                                "License",
                                user?.licenseNumber ?? '',
                              ),
                              _infoCard(
                                Icons.verified_outlined,
                                "Status",
                                (user?.isVerified ?? false)
                                    ? "Verified ✅"
                                    : "Pending ⏳",
                              ),

                              SizedBox(height: 12),

                              // Summary Card
                              _editableCard(
                                title: "نبذة عني",
                                icon: Icons.info_outline,
                                isEditing: _editingSummary,
                                onEdit: () =>
                                    setState(() => _editingSummary = true),
                                onCancel: () =>
                                    setState(() => _editingSummary = false),
                                onSave: () async {
                                  await context.read<AuthCubit>().updateSummary(
                                    summaryController.text,
                                  );
                                  setState(() => _editingSummary = false);
                                },
                                displayChild: Text(
                                  user?.summary?.isNotEmpty == true
                                      ? user!.summary!
                                      : "اضغط تعديل لإضافة نبذة عنك",
                                  style: TextStyle(
                                    color: user?.summary?.isNotEmpty == true
                                        ? Colors.black87
                                        : Colors.grey,
                                    fontSize: 13,
                                    height: 1.5,
                                  ),
                                ),
                                editChild: TextField(
                                  controller: summaryController,
                                  maxLines: 4,
                                  decoration: InputDecoration(
                                    hintText: "اكتب نبذة عنك...",
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),

                              SizedBox(height: 12),

                              // Clinic Card
                              _editableCard(
                                title: "العيادة",
                                icon: Icons.local_hospital_outlined,
                                isEditing: _editingClinic,
                                onEdit: () =>
                                    setState(() => _editingClinic = true),
                                onCancel: () =>
                                    setState(() => _editingClinic = false),
                                onSave: () async {
                                  await context
                                      .read<AuthCubit>()
                                      .updateClinicInfo(
                                        address: addressController.text,
                                        price:
                                            double.tryParse(
                                              priceController.text,
                                            ) ??
                                            0,
                                      );
                                  setState(() => _editingClinic = false);
                                },
                                displayChild: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.location_on,
                                          size: 14,
                                          color: Colors.grey,
                                        ),
                                        SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            user?.clinicAddress?.isNotEmpty ==
                                                    true
                                                ? user!.clinicAddress!
                                                : "لم يتم إضافة العنوان",
                                            style: TextStyle(
                                              color:
                                                  user
                                                          ?.clinicAddress
                                                          ?.isNotEmpty ==
                                                      true
                                                  ? Colors.black87
                                                  : Colors.grey,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.payments_outlined,
                                          size: 14,
                                          color: Colors.grey,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          user?.consultationPrice != null &&
                                                  user!.consultationPrice! > 0
                                              ? "سعر الكشف: "
                                                    "${user.consultationPrice!.toStringAsFixed(0)} جنيه"
                                              : "لم يتم تحديد السعر",
                                          style: TextStyle(
                                            color:
                                                user?.consultationPrice !=
                                                        null &&
                                                    user!.consultationPrice! > 0
                                                ? AppColors.greenColor
                                                : Colors.grey,
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                editChild: Column(
                                  children: [
                                    TextField(
                                      controller: addressController,
                                      decoration: InputDecoration(
                                        labelText: "عنوان العيادة",
                                        hintText:
                                            "مثال: ١٥ شارع التحرير، الدقي",
                                        prefixIcon: Icon(
                                          Icons.location_on_outlined,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: 12),
                                    TextField(
                                      controller: priceController,
                                      keyboardType: TextInputType.number,
                                      decoration: InputDecoration(
                                        labelText: "سعر الكشف",
                                        hintText: "مثال: 300",
                                        prefixIcon: Icon(
                                          Icons.payments_outlined,
                                        ),
                                        suffixText: "جنيه",
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(height: height * 0.04),

                              CustomElevatedButton(
                                colorborder: AppColors.whiteColor,
                                text: "Logout / تسجيل الخروج",
                                backgroundColor: Colors.red,
                          onbuttonClicked: () async {
                            await context.read<AuthCubit>().logout();
                            if (context.mounted) {
                              Navigator.pushNamedAndRemoveUntil(
                                  context,
                                  LoginScreen.route,
                                  (route) => false);
                            }
                          },
                        ),
                            ],
                          ),
                        ),
                        SizedBox(height: height * 0.05),
                      ],
                    ),
                  ),
          ),
        );
      },
    );
  }

  Widget _infoCard(IconData icon, String label, String value) {
    return Container(
      margin: EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.blueColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.blueColor, size: 18),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: Colors.grey, fontSize: 11)),
                Text(
                  value,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _editableCard({
    required String title,
    required IconData icon,
    required bool isEditing,
    required VoidCallback onEdit,
    required VoidCallback onCancel,
    required Future<void> Function() onSave,
    required Widget displayChild,
    required Widget editChild,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, color: AppColors.blueColor, size: 18),
                  SizedBox(width: 8),
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.blueColor,
                    ),
                  ),
                ],
              ),
              isEditing
                  ? Row(
                      children: [
                        TextButton(
                          onPressed: onCancel,
                          child: Text(
                            "إلغاء",
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.blueColor,
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            minimumSize: Size(0, 0),
                          ),
                          onPressed: onSave,
                          child: Text(
                            "حفظ",
                            style: TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ),
                      ],
                    )
                  : IconButton(
                      onPressed: onEdit,
                      icon: Icon(
                        Icons.edit_outlined,
                        color: Colors.grey,
                        size: 18,
                      ),
                    ),
            ],
          ),
          SizedBox(height: 8),
          isEditing ? editChild : displayChild,
        ],
      ),
    );
  }
}
