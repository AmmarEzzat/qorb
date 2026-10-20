import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_list_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_home_screen.dart';
import 'package:shafy/Screens/appointments/widgets/pre_exam_questionnaire_sheet.dart';
import 'package:shafy/Screens/book_appointment_screen.dart';
import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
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

   AppLocalizations get l10n => AppLocalizations.of(context)!;
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'PatientAppointmentsScreen',
      screenClass: 'PatientAppointmentsScreen',
    );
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
          iconTheme: const IconThemeData(color: Colors.white),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacementNamed(
                  context,
                  PatientHomeScreen.route,
                );
              }
            },
          ),
          title: Column(
            children: [
              Text(l10n.myAppointments, style: AppStyles.semi20white),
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
                      AppSpacing.hLG,
                      Text(l10n.noAppointments,
                          style: TextStyle(color: Colors.grey)),
                      AppSpacing.hSM,
                      Text(l10n.bookNewAppointment,
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: AppSpacing.cardPadding,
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
                      padding: EdgeInsets.only(right: AppSizes.spaceLG),
                      margin: AppSpacing.cardMarginBottom,
                      decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                      child: Column(
                        mainAxisAlignment:
                        MainAxisAlignment.center,
                        children: [
                          Icon(Icons.delete, color: Colors.white),
                          Text(l10n.delete,
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: AppSizes.xs)),
                        ],
                      ),
                    ),
                    confirmDismiss: (_) async {
                      bool confirm = false;
                      await showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: Text(l10n.delete),
                          content: Text(
                              l10n.doyouwanttodeletethisappointment),
                          actions: [
                            TextButton(
                                onPressed: () {
                                  confirm = false;
                                  Navigator.pop(context);
                                },
                                child: Text(l10n.cancel)),
                            ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red),
                                onPressed: () {
                                  confirm = true;
                                  Navigator.pop(context);
                                },
                                child: Text(l10n.delete,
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
          label: Text(l10n.bookAppointment,
              style: TextStyle(color: Colors.white)),
        ),
      ),
    );
  }

  Widget _buildAppointmentCard(AppointmentModel apt) {
    return Container(
      margin: AppSpacing.cardMarginBottom,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMD),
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
                    padding: EdgeInsets.all(AppSizes.spaceMD),
                    decoration: BoxDecoration(
                      color: AppColors.greenColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.medical_services_outlined,
                        color: AppColors.greenColor, size: AppSizes.iconMD),
                  ),
                  AppSpacing.wMD,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Dr. ${apt.doctorName}",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: AppSizes.lg,
                          )),
                      Text(apt.doctorSpecialization,
                          style: TextStyle(
                            color: AppColors.greenColor,
                            fontSize: AppSizes.sm,
                          )),
                    ],
                  ),
                ],
              ),
              Container(
                padding: EdgeInsets.symmetric(
                    horizontal: AppSizes.spaceSM, vertical: AppSizes.spaceXS),
                decoration: BoxDecoration(
                  color: apt.statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                ),
                child: Text(apt.statusAr,
                    style: TextStyle(
                      color: apt.statusColor,
                      fontSize: AppSizes.xs,
                      fontWeight: FontWeight.bold,
                    )),
              ),
            ],
          ),

          AppSpacing.hMD,
          Divider(height: 1),
          AppSpacing.hMD,

          Row(
            children: [
              _infoChip(Icons.calendar_today, apt.date),
              AppSpacing.wMD,
              _infoChip(Icons.access_time, apt.time),
            ],
          ),

          if (apt.notes?.isNotEmpty == true) ...[
            AppSpacing.hSM,
            Text("ملاحظات: ${apt.notes}",
                style: TextStyle(color: Colors.grey, fontSize: AppSizes.sm)),
          ],

          if (apt.status == 'pending' || apt.status == 'confirmed') ...[
            AppSpacing.hMD,
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: apt.preExamSummary != null
                      ? Colors.teal.shade700
                      : AppColors.blueColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
                ),
                onPressed: () {
                  PreExamQuestionnaireSheet.show(
                    context,
                    appointmentId: apt.id,
                    initialSummary: apt.preExamSummary,
                  );
                },
                icon: Icon(
                  apt.preExamSummary != null
                      ? Icons.edit_note
                      : Icons.assignment_outlined,
                  color: Colors.white,
                  size: AppSizes.iconSM,
                ),
                label: Text(
                  apt.preExamSummary != null
                      ? "تعديل ملخص قبل الكشف 📋"
                      : "تعبئة ملخص قبل الكشف 📋",
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ],

          if (apt.status == 'pending') ...[
            AppSpacing.hSM,
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
                ),
                onPressed: () => context
                    .read<AppointmentCubit>()
                    .cancelAppointment(apt.id),
                child: Text(l10n.cancelappointment,
                    style: TextStyle(color: Colors.red)),
              ),
            ),
          ],

          // ← تلميح إنه قابل للحذف
          if (apt.status == 'completed' ||
              apt.status == 'cancelled') ...[
            AppSpacing.hSM,
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(Icons.swipe_left,
                    size: AppSizes.sm, color: Colors.grey.shade400),
                AppSpacing.wXS,
                Text(l10n.swipeToDelete,
                    style: TextStyle(
                        color: Colors.grey.shade400, fontSize: AppSizes.xs)),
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
        Icon(icon, size: AppSizes.sm, color: Colors.grey),
        AppSpacing.wXS,
        Text(text,
            style: TextStyle(color: Colors.grey, fontSize: AppSizes.sm)),
      ],
    );
  }
}
