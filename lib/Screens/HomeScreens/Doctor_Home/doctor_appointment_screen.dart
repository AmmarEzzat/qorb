import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';

class DoctorAppointmentsScreen extends StatefulWidget {
  static const String route = "DoctorAppointmentsScreen";
  const DoctorAppointmentsScreen({super.key});

  @override
  State<DoctorAppointmentsScreen> createState() =>
      _DoctorAppointmentsScreenState();
}

class _DoctorAppointmentsScreenState
    extends State<DoctorAppointmentsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    context.read<AppointmentCubit>().getDoctorAppointments();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: AppColors.blueColor,
          iconTheme: IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Column(
            children: [
              Text("Appointments", style: AppStyles.semi20white),
              Text("المواعيد", style: AppStyles.w800white),
            ],
          ),
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            isScrollable: true,
            tabs: const [
              Tab(text: "الكل"),
              Tab(text: "انتظار"),
              Tab(text: "مؤكد"),
              Tab(text: "مكتمل"),
            ],
          ),
        ),
        body: BlocBuilder<AppointmentCubit, AppointmentState>(
          builder: (context, state) {
            if (state is AppointmentLoading) {
              return Center(child: CircularProgressIndicator());
            }
            if (state is AppointmentSuccess) {
              return TabBarView(
                controller: _tabController,
                children: [
                  _buildList(state.appointments),
                  _buildList(state.appointments
                      .where((a) => a.status == 'pending').toList()),
                  _buildList(state.appointments
                      .where((a) => a.status == 'confirmed').toList()),
                  _buildList(state.appointments
                      .where((a) => a.status == 'completed').toList()),
                ],
              );
            }
            return Center(child: Text("لا يوجد مواعيد"));
          },
        ),
      ),
    );
  }

  Widget _buildList(List<AppointmentModel> appointments) {
    if (appointments.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_busy,
                size: 60, color: Colors.grey.shade300),
            SizedBox(height: 16),
            Text("لا يوجد مواعيد",
                style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.all(16),
      itemCount: appointments.length,
      itemBuilder: (context, index) {
        final apt = appointments[index];
        return _buildAppointmentCard(apt);
      },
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
                  CircleAvatar(
                    radius: 20,
                    backgroundColor:
                    AppColors.blueColor.withOpacity(0.1),
                    child: Icon(Icons.person,
                        color: AppColors.blueColor, size: 20),
                  ),
                  SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(apt.patientName,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          )),
                      Text("${apt.date} - ${apt.time}",
                          style: TextStyle(
                              color: Colors.grey, fontSize: 12)),
                      // ← رقم المريض هنا
                      if (apt.patientPhone.isNotEmpty)
                        Row(
                          children: [
                            Icon(Icons.phone_outlined,
                                size: 12, color: AppColors.blueColor),
                            SizedBox(width: 4),
                            Text(apt.patientPhone,
                                style: TextStyle(
                                  color: AppColors.blueColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                )),
                          ],
                        ),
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

          if (apt.notes?.isNotEmpty == true) ...[
            SizedBox(height: 8),
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.notes, size: 14, color: Colors.grey),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(apt.notes ?? '',
                        style: TextStyle(
                            color: Colors.grey, fontSize: 12)),
                  ),
                ],
              ),
            ),
          ],

          SizedBox(height: 12),

          if (apt.status == 'pending')
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.greenColor,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => context
                        .read<AppointmentCubit>()
                        .confirmAppointment(apt.id),
                    child: Text("تأكيد ✅",
                        style: TextStyle(color: Colors.white)),
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => context
                        .read<AppointmentCubit>()
                        .cancelAppointment(apt.id),
                    child: Text("إلغاء ❌",
                        style: TextStyle(color: Colors.red)),
                  ),
                ),
              ],
            ),

          if (apt.status == 'confirmed')
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.blueColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () => context
                    .read<AppointmentCubit>()
                    .completeAppointment(apt.id),
                child: Text("إنهاء الموعد 🏁",
                    style: TextStyle(color: Colors.white)),
              ),
            ),
        ],
      ),
    );
  }
}