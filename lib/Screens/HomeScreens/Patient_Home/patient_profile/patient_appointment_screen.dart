import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_list_screen.dart';
import 'package:shafy/Screens/book_appointment_screen.dart';
import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';

class PatientAppointmentsScreen extends StatefulWidget {
  static const String route = "PatientAppointmentsScreen";
  const PatientAppointmentsScreen({super.key});

  @override
  State<PatientAppointmentsScreen> createState() =>
      _PatientAppointmentsScreenState();
}

class _PatientAppointmentsScreenState
    extends State<PatientAppointmentsScreen> {

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        context.read<AppointmentCubit>().getPatientAppointments();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: AppColors.greenColor,
          iconTheme: IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Column(
            children: [
              Text("My Appointments", style: AppStyles.semi20white),
              Text("مواعيدي", style: AppStyles.w800white),
            ],
          ),
        ),
        body: BlocBuilder<AppointmentCubit, AppointmentState>(
          builder: (context, state) {
            if (state is AppointmentLoading) {
              return Center(child: CircularProgressIndicator());
            }
            if (state is AppointmentSuccess) {
              if (state.appointments.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.event_note,
                          size: 80, color: Colors.grey.shade300),
                      SizedBox(height: 16),
                      Text("لا يوجد مواعيد",
                          style: TextStyle(color: Colors.grey)),
                      SizedBox(height: 8),
                      Text("احجز موعد مع طبيبك",
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: EdgeInsets.all(16),
                itemCount: state.appointments.length,
                itemBuilder: (context, index) {
                  final apt = state.appointments[index];
                  final canDelete =
                      apt.status == 'completed' ||
                          apt.status == 'cancelled';

                  final card = _buildAppointmentCard(apt);

                  if (!canDelete) return card;

                  // ← قابل للحذف لو مكتمل أو ملغي
                  return Dismissible(
                    key: Key(apt.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: EdgeInsets.only(right: 16),
                      margin: EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        mainAxisAlignment:
                        MainAxisAlignment.center,
                        children: [
                          Icon(Icons.delete, color: Colors.white),
                          Text("حذف",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10)),
                        ],
                      ),
                    ),
                    confirmDismiss: (_) async {
                      bool confirm = false;
                      await showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: Text("حذف الموعد"),
                          content: Text(
                              "هل تريد حذف هذا الموعد؟"),
                          actions: [
                            TextButton(
                                onPressed: () {
                                  confirm = false;
                                  Navigator.pop(context);
                                },
                                child: Text("إلغاء")),
                            ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red),
                                onPressed: () {
                                  confirm = true;
                                  Navigator.pop(context);
                                },
                                child: Text("حذف",
                                    style: TextStyle(
                                        color: Colors.white))),
                          ],
                        ),
                      );
                      return confirm;
                    },
                    onDismissed: (_) {
                      context.read<AppointmentCubit>()
                          .deleteAppointment(apt.id);
                    },
                    child: card,
                  );
                },
              );
            }
            return SizedBox();
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: "patient_appointments_fab",
          backgroundColor: AppColors.greenColor,
          onPressed: () async {
            await Navigator.pushNamed(
              context,
              DoctorsListScreen.route,
            );
            if (context.mounted) {
              context.read<AppointmentCubit>()
                  .getPatientAppointments();
            }
          },
          icon: Icon(Icons.add, color: Colors.white),
          label: Text("حجز موعد جديد",
              style: TextStyle(color: Colors.white)),
        ),
      ),
    );
  }

  Widget _buildAppointmentCard(AppointmentModel apt) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: apt.statusColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.greenColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.medical_services_outlined,
                        color: AppColors.greenColor, size: 24),
                  ),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Dr. ${apt.doctorName}",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          )),
                      Text(apt.doctorSpecialization,
                          style: TextStyle(
                            color: AppColors.greenColor,
                            fontSize: 12,
                          )),
                    ],
                  ),
                ],
              ),
              Container(
                padding: EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: apt.statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(apt.statusAr,
                    style: TextStyle(
                      color: apt.statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    )),
              ),
            ],
          ),

          SizedBox(height: 12),
          Divider(height: 1),
          SizedBox(height: 12),

          Row(
            children: [
              _infoChip(Icons.calendar_today, apt.date),
              SizedBox(width: 12),
              _infoChip(Icons.access_time, apt.time),
            ],
          ),

          if (apt.notes?.isNotEmpty == true) ...[
            SizedBox(height: 8),
            Text("ملاحظات: ${apt.notes}",
                style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],

          if (apt.status == 'pending') ...[
            SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () => context
                    .read<AppointmentCubit>()
                    .cancelAppointment(apt.id),
                child: Text("إلغاء الموعد",
                    style: TextStyle(color: Colors.red)),
              ),
            ),
          ],

          // ← تلميح إنه قابل للحذف
          if (apt.status == 'completed' ||
              apt.status == 'cancelled') ...[
            SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(Icons.swipe_left,
                    size: 14, color: Colors.grey.shade400),
                SizedBox(width: 4),
                Text("اسحب للحذف",
                    style: TextStyle(
                        color: Colors.grey.shade400, fontSize: 11)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoChip(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey),
        SizedBox(width: 4),
        Text(text,
            style: TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }
}