import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_profile/patient_drawer.dart';
import 'package:shafy/Screens/notification/notification_screen.dart';
import '../../../features/view_model/auth_cubit.dart';
import '../../../features/view_model/auth_state.dart';
import '../../../utils/Colors.dart';
import '../../../utils/app_Styles.dart';
import '../../../widget/medication_card.dart';
import '../../../widget/stat_card.dart';
import 'medical_record_card.dart';

class PatientHomeScreen extends StatefulWidget {
  static String route = "PatientHomeScreen";

  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  File? _profileImage;

  @override
  void initState() {
    super.initState();
    context.read<AuthCubit>().getCurrentUser();
  }

  Future<void> pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => _profileImage = File(picked.path));
    }
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        final user = context.read<AuthCubit>().currentUser;

        return Scaffold(
          drawer: PatientDrawer(),
          backgroundColor: Colors.grey.shade100,
          resizeToAvoidBottomInset: false,
          body: Column(
            children: [
              Container(
                width: double.infinity,
                padding: EdgeInsetsGeometry.only(
                  bottom: height * 0.001,
                  left: width * 0.03,
                  right: width * 0.03,
                  top: height * 0.02,
                ),
                decoration: BoxDecoration(
                  color: AppColors.greenColor,
                  borderRadius: BorderRadiusGeometry.only(
                    bottomLeft: Radius.circular(35),
                    bottomRight: Radius.circular(35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: height * 0.025),

                    // Menu + Notification
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Builder(
                          builder: (context) => InkWell(
                            onTap: () => Scaffold.of(context).openDrawer(),
                            child: Icon(Icons.menu,
                                color: Colors.white, size: 30),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pushNamed(
                              context, NotificationsScreen.route),
                          child: Stack(
                            children: [
                              Icon(Icons.notifications_outlined,
                                  color: Colors.white, size: 30),
                              Positioned(
                                right: 0,
                                top: 0,
                                child: Container(
                                  padding: EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text('9',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                      )),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: height * 0.024),

                    // Profile
                    // لفيت الـ Column بـ SizedBox.expand أو Container ممتد العرض عشان تضمن إن السنترة تشتغل على الشاشة كلها صح
                    Container(
                      width: double.infinity, // يضمن السنترة في نص الشاشة بالظبط
                      padding: const EdgeInsets.symmetric(vertical: 16.0), // مسافة أمان فوق وتحت
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // صورة البروفايل مع تأثير احترافي خفيف (Shadow) عشان تظهر بشكل أفضل على الخلفية الخضراء
                          GestureDetector(
                            onTap: pickImage,
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: CircleAvatar(
                                radius: 45, // كبرت الحجم سنة بسيطة عشان التوازن البصري (من 35 لـ 45)
                                backgroundColor: Colors.white,
                                backgroundImage: _profileImage != null
                                    ? FileImage(_profileImage!) as ImageProvider
                                    : null,
                                child: _profileImage == null
                                    ? Icon(
                                  Icons.person_outline,
                                  color: AppColors.greenColor,
                                  size: 40,
                                )
                                    : null,
                              ),
                            ),
                          ),


                          SizedBox(height: height * 0.02),


                          Text(
                            user?.name ?? 'Patient',
                            style: AppStyles.semi20white,
                            textAlign: TextAlign.center,
                          ),


                          if (user?.name != null && user!.name!.isNotEmpty) ...[
                            SizedBox(height: height * 0.01),
                            Text(
                              user?.name ?? '',
                              style: AppStyles.w800white.copyWith(
                                color: Colors.white.withOpacity(0.9),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],

                           SizedBox(height: height*0.01),


                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              "@${user?.username ?? ''}  •  age: ${user?.age ?? ''}",
                              style: AppStyles.w800white.copyWith(
                                fontSize: 14,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: height * 0.04),
                  ],
                ),
              ),

              Transform.translate(
                offset: Offset(0, -40),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: width * 0.05),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      StatCard(number: "12", label: "Records"),
                      StatCard(number: "8", label: "Visits"),
                      StatCard(number: "5", label: "Reminders"),
                    ],
                  ),
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: width * 0.05),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Today's Medications",
                              style: AppStyles.semi16black),
                        ],
                      ),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
                        itemCount: 5,
                        itemBuilder: (context, index) => MedicineCard(
                          name: "Paracetamol",
                          dose: "500 باراسيتامول",
                          time: "2:00 PM",
                        ),
                      ),

                      SizedBox(height: 16),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Medical Records",
                              style: AppStyles.semi16black),
                        ],
                      ),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
                        itemCount: 5,
                        itemBuilder: (context, index) => MedicalRecordCard(
                          title: "Common Cold",
                          type: "Prescription",
                          doctor: "Dr. Ahmed",
                          date: "2024-03-28",
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}