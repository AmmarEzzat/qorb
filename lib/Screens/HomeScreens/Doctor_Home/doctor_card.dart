import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_details_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_list_screen.dart';
import 'package:shafy/Screens/book_appointment_screen.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/widget/rating_widget.dart';

class DoctorCard extends StatelessWidget {
  final int index;
  final UserModel doctor;
  const DoctorCard({required this.doctor,required this.index});

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.greenColor,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar
                Container(

                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: AppColors.blueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: doctor.photoUrl != null

                      ? ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(
                      doctor.photoUrl!,
                      fit: BoxFit.cover,


                      errorBuilder: (_, __, ___) =>
                          Icon(Icons.medical_services_outlined,
                              color: AppColors.blueColor, size: 40),
                    ),
                  )
                      : Icon(Icons.medical_services_outlined,
                      color: AppColors.blueColor, size: 45),
                ),

                SizedBox(width: width*0.05),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                                "D. ${doctor.name ?? ''}",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                )),
                          ),
                          if (doctor.isVerified == true)
                            Row(
                              children: [
                                Icon(Icons.verified,
                                    color: Colors.green, size: 14),
                                SizedBox(width: 2),
                                Text("موثق",
                                    style: TextStyle(
                                      color: Colors.green,
                                      fontSize: 10,
                                    )),
                              ],
                            ),
                        ],
                      ),
                      SizedBox(height: height*0.01),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.blueColor.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                            doctor.specialization ?? '',
                            style: TextStyle(
                              color: AppColors.blueColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            )),
                      ),
                      if (doctor.summary?.isNotEmpty == true) ...[
                        SizedBox(height: height*0.01),
                        Text(
                            doctor.summary!.length > 60
                                ? '${doctor.summary!.substring(0, 60)}...'
                                : doctor.summary!,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 11,
                              height: 1.4,
                            )),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          Divider(height: 1, color: Colors.grey.shade100),
          RatingWidget(
            doctorId: doctor.uid,
            interactive: false,
          ),
          Divider(height: 1, color: Colors.grey.shade100),
          Padding(
            padding: EdgeInsets.symmetric(
                horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.badge_outlined,
                        size: 14, color: Colors.grey),
                    SizedBox(width: width*0.01),
                    Text(
                        doctor.licenseNumber?.isNotEmpty == true
                            ? "نقابة: ${doctor.licenseNumber}"
                            : "طبيب مسجل",
                        style: TextStyle(
                            color: Colors.grey, fontSize: 11)),
                  ],

                ),
                FloatingActionButton.extended(
                  heroTag: "doctor_$index",
                  backgroundColor: AppColors.greenColor,
    onPressed: () async {

    await Navigator.pushNamed(
    context,
    DoctorDetailsScreen.route,
    arguments: doctor,
    );

    if (context.mounted) {
    context.read<AppointmentCubit>()
        .getPatientAppointments();
    }



                    if (context.mounted) {
                      context.read<AppointmentCubit>();
                          BookAppointmentScreen.route;
                    }
                  },
                  icon: Icon(Icons.add, color: Colors.white),
                  label: Text(
                    "حجز موعد جديد",
                    style: TextStyle(color: Colors.white),
                  ),
                )

              ],
            ),
          ),
        ],
      ),
    );
  }
}