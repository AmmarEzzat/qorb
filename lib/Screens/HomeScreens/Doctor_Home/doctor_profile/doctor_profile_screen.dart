import 'package:flutter/material.dart';
import '../../../../utils/Colors.dart';
import '../../../../utils/app_Styles.dart';
import '../../../../widget/custom_elevated_button.dart';


class DoctorProfileScreen extends StatelessWidget {
  static const String route = "DoctorProfileScreen";

  const DoctorProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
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
                    CircleAvatar(
                      radius: 45,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.medical_services_outlined,
                          color: AppColors.blueColor, size: 50),
                    ),
                    SizedBox(height: height*0.02),
                    Text("Dr. Ammar Ezzat", style: AppStyles.semi20white),
                    Text("د. عمار عزت", style: AppStyles.w800white),
                    SizedBox(height: height*0.02),
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text("Cardiologist",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          )),
                    ),
                  ],
                ),
              ),

              SizedBox(height: height*0.05),

              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    _buildInfoCard(
                      icon: Icons.email_outlined,
                      label: "Email / البريد",
                      value: "dr.ammar@gmail.com",
                      color: AppColors.blueColor,
                    ),
                    _buildInfoCard(
                      icon: Icons.phone_outlined,
                      label: "Phone / الهاتف",
                      value: "01012345678",
                      color: AppColors.blueColor,
                    ),
                    _buildInfoCard(
                      icon: Icons.medical_services_outlined,
                      label: "Specialization / التخصص",
                      value: "Cardiologist",
                      color: AppColors.blueColor,
                    ),
                    _buildInfoCard(
                      icon: Icons.badge_outlined,
                      label: "License / رقم النقابة",
                      value: "123456",
                      color: AppColors.blueColor,
                    ),
                    _buildInfoCard(
                      icon: Icons.verified_outlined,
                      label: "Status / الحالة",
                      value: "Verified ✅",
                      color: AppColors.blueColor,
                    ),

                    SizedBox(height: height*0.04),

                    CustomElevatedButton(
                      text: "Logout / تسجيل الخروج",
                      backgroundColor: Colors.red,
                      onbuttonClicked: () {
                        // بعدين Firebase Auth signOut
                      },
                    ),
                  ],
                ),
              ),
              SizedBox(height: height*0.08),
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