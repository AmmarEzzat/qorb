import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/auth/login/login_screen.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import '../../../../utils/Colors.dart';
import '../../../../utils/app_Styles.dart';
import '../../../../widget/custom_elevated_button.dart';

class DoctorProfileScreen extends StatelessWidget {
  static const String route = "DoctorProfileScreen";

  const DoctorProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthCubit>().currentUser;
    var height = MediaQuery.of(context).size.height;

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
        body: SingleChildScrollView(
          child: Column(
            children: [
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
                    CircleAvatar(
                      radius: 45,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.medical_services_outlined,
                          color: AppColors.blueColor, size: 50),
                    ),
                    SizedBox(height: height * 0.02),
                    Text("Dr. ${user?.name ?? ''}",
                        style: AppStyles.semi20white),
                    Text("د. ${user?.name ?? ''}",
                        style: AppStyles.w800white),
                    SizedBox(height: height * 0.01),
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(user?.specialization ?? '',
                          style: TextStyle(
                              color: Colors.white, fontSize: 13)),
                    ),
                  ],
                ),
              ),

              SizedBox(height: height * 0.04),

              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    _buildInfoCard(
                      icon: Icons.email_outlined,
                      label: "Email / البريد",
                      value: user?.email ?? '',
                      color: AppColors.blueColor,
                    ),
                    _buildInfoCard(
                      icon: Icons.medical_services_outlined,
                      label: "Specialization / التخصص",
                      value: user?.specialization ?? '',
                      color: AppColors.blueColor,
                    ),
                    _buildInfoCard(
                      icon: Icons.badge_outlined,
                      label: "License / رقم النقابة",
                      value: user?.licenseNumber ?? '',
                      color: AppColors.blueColor,
                    ),
                    _buildInfoCard(
                      icon: Icons.verified_outlined,
                      label: "Status / الحالة",
                      value: (user?.isVerified ?? false)
                          ? "Verified ✅"
                          : "Pending ⏳",
                      color: AppColors.blueColor,
                    ),

                    SizedBox(height: height * 0.04),

                    CustomElevatedButton(
                      text: "Logout / تسجيل الخروج",
                      backgroundColor: Colors.red,
                      onbuttonClicked: () async { // 1. تحويل الدالة إلى async
                        try {
                          // 2. انتظار انتهاء عملية تسجيل الخروج وتصفير الذاكرة تماماً
                          await context.read<AuthCubit>().logout();

                          // 3. التأكد من أن السياق ما زال موجوداً قبل التوجيه (حسب تحديثات فلاتر الحديثة)
                          if (context.mounted) {
                            Navigator.pushNamedAndRemoveUntil(
                              context,
                              LoginScreen.route,
                                  (route) => false, // مسح كل الشاشات السابقة من الـ Stack
                            );
                          }
                        } catch (e) {
                          // يمكنك إظهار رسالة خطأ هنا إذا فشل تسجيل الخروج لأي سبب
                          print("Logout failed: $e");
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
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(color: Colors.grey, fontSize: 12)),
                Text(value,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}