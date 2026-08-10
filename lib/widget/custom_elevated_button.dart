
import 'package:flutter/material.dart';


import '../utils/Colors.dart';
import '../utils/app_spacing.dart';
import '../utils/app_sizes.dart';
import '../utils/app_Styles.dart';

class CustomElevatedButton extends StatelessWidget {
  Color? backgroundColor;
  Widget? preffixIcobbutton;
  TextStyle? stylebutton;
  Color? colorborder;
  String text;
  Function onbuttonClicked;

  CustomElevatedButton({
    super.key,
    this.backgroundColor,
    this.preffixIcobbutton,
    required this.text,
    this.stylebutton,
    this.colorborder,
    required this.onbuttonClicked
  });

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor ?? AppColors.blueColor,
        padding: EdgeInsets.symmetric(
          horizontal: AppSizes.w(3),
          vertical: AppSizes.h(2),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusXL),
          side: BorderSide(
            width: 2,
            color: colorborder ?? AppColors.blueColor,
          ),
        ),
      ),
      onPressed: () {
        onbuttonClicked();
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          preffixIcobbutton ?? SizedBox(),

          Text(text,
              style: stylebutton ?? AppStyles.semi20white,
          ),
        ],
      ),
    );
  }
}