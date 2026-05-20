import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_profile/doctor_drawer.dart';
import 'package:shafy/Screens/notification/notification_screen.dart';



import '../../../features/view_model/auth_cubit.dart';
import '../../../features/view_model/auth_state.dart';
import '../../../utils/Colors.dart';
import '../../../utils/app_Styles.dart';
import '../../../widget/patient_card.dart';
import '../../../widget/stat_card.dart';
import 'search_patient_screen.dart';

class DoctorHomeScreen extends StatefulWidget {
  static String route = "DoctorHomeScreen";

  const DoctorHomeScreen({super.key});

  @override
  State<DoctorHomeScreen> createState() => _DoctorHomeScreenState();
}

class _DoctorHomeScreenState extends State<DoctorHomeScreen> {
  @override
  void initState() {
    super.initState();
    context.read<AuthCubit>().getCurrentUser();
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        final user = context.read<AuthCubit>().currentUser;

        return SafeArea(
          child: Scaffold(
            drawer: DoctorDrawer(), // ← ضيف Drawer هنا
            resizeToAvoidBottomInset: false,
            backgroundColor: Colors.grey.shade100,
            body: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: EdgeInsetsGeometry.only(
                    bottom: height * 0.002,
                    left: width * 0.03,
                    right: width * 0.03,
                    top: height * 0.02,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.blueColor,
                    borderRadius: BorderRadiusGeometry.only(
                      bottomLeft: Radius.circular(30),
                      bottomRight: Radius.circular(30),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // ← Menu بيفتح الـ Drawer
                          Builder(
                            builder: (context) => InkWell(
                              onTap: () => Scaffold.of(context).openDrawer(),
                              child: Icon(Icons.menu, color: Colors.white, size: 30),
                            ),
                          ),
                          // Notification Icon
                          InkWell(
                            onTap: () => Navigator.pushNamed(
                                context, NotificationsScreen.route),
                            child: Icon(Icons.notifications_outlined,
                                color: Colors.white, size: 30),
                          ),
                        ],
                      ),
                      SizedBox(height: height * 0.024),

                      // ← بيانات الدكتور الحقيقية
                      Text("Dr. ${user?.name ?? 'Doctor'}",
                          style: AppStyles.semi20white),
                      Text(user?.name ?? '', style: AppStyles.w800white),
                      Text(user?.specialization ?? '',
                          style: AppStyles.w800white),

                      SizedBox(height: height * 0.015),
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(
                            context, SearchPatientScreen.route),
                        child: AbsorbPointer(
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.whiteColor,
                              borderRadius: BorderRadius.circular(25),
                            ),
                            child: TextField(
                              enabled: false,
                              decoration: InputDecoration(
                                hintText: "Search Patients by User Name...",
                                prefixIcon: Icon(Icons.search, color: Colors.grey),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(vertical: 15),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: height * 0.055),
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
                        StatCard(number: "24", label: "Today"),
                        StatCard(number: "156", label: "This Week"),
                        StatCard(number: "180", label: "Total"),
                      ],
                    ),
                  ),
                ),

                Padding(
                  padding: EdgeInsets.only(
                      left: width * 0.02, right: width * 0.6),
                  child: Text("Recent Patients",
                      style: AppStyles.semi16black),
                ),

                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.symmetric(
                      horizontal: width * 0.05,
                      vertical: height * 0.02,
                    ),
                    itemCount: 3,
                    itemBuilder: (context, index) => PatientCard(
                      name: "Ammar Ezzat",
                      nameAr: "عمار عزت",
                      username: "marzt",
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
