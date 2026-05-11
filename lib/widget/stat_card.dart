import 'package:flutter/material.dart';


import '../utils/Colors.dart';
import '../utils/app_Styles.dart';

class StatCard extends StatelessWidget {
  String number;
  String label;

   StatCard({super.key , required this.number,required this.label});

  @override
  Widget build(BuildContext context) {
    var height=MediaQuery.of(context).size.height;
    var width=MediaQuery.of(context).size.width;

    return Container(
padding: EdgeInsets.symmetric(vertical: height*0.03 ,horizontal:width*0.05 ),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),


      ),
      child: Column(

        children: [
          Text(number,style: AppStyles.semi16black.copyWith(fontSize: 25),),
          SizedBox(height:height *0.02,),
          Text(label,style: TextStyle(color: AppColors.greyColor,fontSize: 15,fontWeight: FontWeight.w800),),


        ],

      ),


    );
  }
}
