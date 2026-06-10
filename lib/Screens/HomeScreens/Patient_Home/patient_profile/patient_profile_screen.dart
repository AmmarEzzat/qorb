import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/auth/login/login_screen.dart';

import '../../../../features/view_model/auth_cubit.dart';
import '../../../../utils/Colors.dart';
import '../../../../utils/app_Styles.dart';
import '../../../../widget/custom_elevated_button.dart';


class PatientProfileScreen extends StatelessWidget {
  static const String route = "PatientProfileScreen";

  const PatientProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthCubit>().currentUser;
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: AppColors.greenColor,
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
              // Header
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: 24),
                decoration: BoxDecoration(
                  color: AppColors.greenColor,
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
                      child: Icon(Icons.person,
                          color: AppColors.greenColor, size: 50),
                    ),
                    SizedBox(height:  height*0.02),
                    Text(user?.name ?? '', style: AppStyles.semi20white),
                    Text(user?.email ?? '', style: AppStyles.w800white),
                    SizedBox(height: height*0.02),
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(user?.username ?? '',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          )),
                    ),
                  ],
                ),
              ),

              SizedBox(height: height*0.05),

              // Info Cards
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    _buildInfoCard(
                      icon: Icons.email_outlined,
                      label: "Email / البريد",
                      value: user?.email ?? '',
                    ),
                    _buildInfoCard(
                      icon: Icons.phone_outlined,
                      label: "Phone / الهاتف",
                      value: "01012345678",
                    ),
                    _buildInfoCard(
                      icon: Icons.cake_outlined,
                      label: "Age / العمر",
                      value: user?.age ?? '',
                    ),
                    _buildInfoCard(
                      icon: Icons.alternate_email,
                      label: "Username",
                      value: user?.username ?? '',
                    ),

                    SizedBox(height: height*0.05),

                    // Logout Button
                    CustomElevatedButton(
                      text: "Logout / تسجيل الخروج",
                      backgroundColor: Colors.red,
                        onbuttonClicked: () async {

                          await context.read<AuthCubit>().logout();

                          if (context.mounted) {

                            Navigator.pushNamedAndRemoveUntil(
                              context,
                              LoginScreen.route,
                                  (route) => false,
                            );

                          }
                        }
                    ),
                  ],
                ),
              ),
              SizedBox(height:height*0.05),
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
              color: AppColors.greenColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.greenColor, size: 20),
          ),
          SizedBox(width: 12),
          Column(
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
        ],
      ),
    );
  }
}