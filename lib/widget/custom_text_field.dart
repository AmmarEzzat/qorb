
import 'package:flutter/material.dart';

import '../utils/app_sizes.dart';
import '../utils/Colors.dart';

class CustomTextField extends StatelessWidget {
  Color? borderColor;
  String hintText;
  String? labelText;
  Widget? suffixIcon;
  Widget? prefixIcon;
  TextEditingController?controller;
  int? maxLines;
  TextInputType?keyboardType;
  TextStyle? hintStyle;
  TextStyle? labelStyle;
  TextStyle? style;
  bool obscureText;

  String? Function(String?)? validator;
  CustomTextField({
    super.key,
    this.borderColor,
    this.hintStyle,
    this.controller,
    this.validator,
    this.keyboardType,
    required this.hintText,
    this.labelText,
    this.prefixIcon,
    this.suffixIcon,
    this.labelStyle,
    this.style,
    this.obscureText=false,
    this.maxLines
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(

      controller: controller,
      cursorColor: AppColors.blackColor,
      // style: style ?? AppStyles.semi16black,
      obscureText: obscureText,
      validator: validator,
      maxLines:maxLines ,
      keyboardType: keyboardType,
      decoration: InputDecoration(

        hintText: hintText,
        suffixIcon: suffixIcon,
        prefixIcon: prefixIcon,
        labelText: labelText ,
        labelStyle: labelStyle,


        // hintStyle: hintStyle ?? AppStyles.semi16grey,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLG,),

          borderSide: BorderSide(
            color: borderColor ?? AppColors.greyColor,
            width: 20,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLG,

          ),

          borderSide: BorderSide(color: AppColors.redColor, width: 2),
        ),
      ),
    );
  }
}