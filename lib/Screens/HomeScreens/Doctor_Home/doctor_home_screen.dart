import 'package:flutter/material.dart';



import '../../../utils/Colors.dart';
import '../../../utils/app_Styles.dart';
import '../../../widget/patient_card.dart';
import '../../../widget/stat_card.dart';
import '../Patient_Home/search_patient_screen.dart';

class DoctorHomeScreen extends StatelessWidget {
  static String route = "DoctorHomeScreen";

  const DoctorHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return SafeArea(
      child: Scaffold(
        resizeToAvoidBottomInset: false,

        backgroundColor: Colors.grey.shade100,
        body: Column(
          children: [
            Container(
              width: double.infinity,

              padding: EdgeInsetsGeometry.only(
                bottom: height*0.002,
                left: width*0.03,
                right: width*0.03,
                top: height*0.02,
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
                      InkWell(
                          onTap:(){  Future.delayed(Duration(milliseconds: 300), () {
        // Navigator.pushNamed(context, DoctorHomeScreen.route);
        });
        },
                          child: Icon(Icons.menu, color: Colors.white, size: 30)),


                      Stack(
                        children: [

                          InkWell(
                            onTap: () {
                              // setState(() => selectedIndex = 0);

                              // بعد ما يختار ينتقل
                              Future.delayed(Duration(milliseconds: 300), () {
                                // Navigator.pushNamed(context, DoctorHomeScreen.route);
                              });
                            },
                            child: Icon(


                              Icons.notifications_outlined,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: Container(
                              padding: EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '9',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: height * 0.024),
                  Text("Dr.Ammar Ezzat", style: AppStyles.semi20white),
                  Text("د.عمار عزت", style: AppStyles.w800white),
                  Text("Cardiologist", style: AppStyles.w800white),
                  SizedBox(height: height * 0.015),
                  GestureDetector(
                    onTap: (){

                      Navigator.pushNamed(context, SearchPatientScreen.route);

                    },
                    child: AbsorbPointer(
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.whiteColor,
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: TextField(
                          enabled: false,
                          onChanged: (value) {
                            // بعدين هنفلتر هنا من Firebase
                          },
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



                  SizedBox(height:height *0.055,),

                ],
              ),
            ),
            Transform.translate(offset: Offset(0, -40),child:


            Padding(
              padding:  EdgeInsets.symmetric(horizontal: width*0.05),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  StatCard(number: "24", label: "Today"),
                  StatCard(number: "156", label: "This Week"),
                  StatCard(number: "180", label: "Total"),
                ],
              ),
            )

              ,),

            Padding(
              padding:  EdgeInsets.only(left: width *0.02,right:width *0.6),
              child: Text("Recents Patients",style: AppStyles.semi16black,),
            ),




       Expanded(
         child: ListView.builder(itemBuilder: (context, index) {

           return PatientCard(name: "Ammar Ezzat", nameAr: "عمار عزت", username: "marzt");

         },
         padding: EdgeInsets.symmetric(horizontal: width*0.05,vertical: height*0.02),
         itemCount: 20,
         ),
       )

          ],
        ),
      ),
    );
  }
}
