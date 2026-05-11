import 'package:flutter/material.dart';


import '../../../utils/Colors.dart';
import '../../../utils/app_Styles.dart';
import '../../../widget/custom_text_field.dart';
import '../../../widget/medication_card.dart';
import '../../../widget/stat_card.dart';
import 'medical_record_card.dart';

class PatientHomeScreen extends StatelessWidget {
  static String route="PatientHomeScreen";

  const PatientHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {

    var height=MediaQuery.of(context).size.height;
    var width=MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
resizeToAvoidBottomInset: false,

      body: Column(


        children: [


          Container(
            width: double.infinity,

            padding: EdgeInsetsGeometry.only(
              bottom: height*0.001,
              left: width*0.03,
              right: width*0.03,
              top: height*0.02,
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                        onTap:(){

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



                Row(


                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [

Column(children: [

  Row(children: [ CircleAvatar(


    child: Icon(Icons.person_outline,color: AppColors.greyColor,size: 30,),



    radius: 30,
  ),
    SizedBox(width: width*0.09,),
    Text("Ammar Ezzat", style: AppStyles.semi20white),

  ],),




  Text("عمار عزت", style: AppStyles.w800white),
  Text("ammar@marzt - age:21", style: AppStyles.w800white),
],),


                  ],
                ),


                SizedBox(height:height *0.070,),

              ],
            ),
          ),
          Transform.translate(offset: Offset(0, -40),child:


          Padding(
            padding:  EdgeInsets.symmetric(horizontal: width*0.05),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                StatCard(number: "12", label: "Records"),
                StatCard(number: "8", label: "Visits"),
                StatCard(number: "5", label: "Reminders"),
                
              ],
              
            ),
          )

            ,),

          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: width * 0.05),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Today's Medications
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Today's Medications", style: AppStyles.semi16black),
                      // Text("View All",
                      //     style: TextStyle(color: AppColors.greenColor)),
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



                  // Medical Records
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Medical Records", style: AppStyles.semi16black),
                      // Text("View All",
                      //     style: TextStyle(color: AppColors.greenColor)),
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
  }
}
