import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_list_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_home_screen.dart';
import 'package:shafy/Screens/appointments/widgets/pre_exam_questionnaire_sheet.dart';
import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/appoinment_format.dart';

class PatientAppointmentsScreen extends StatefulWidget {
  static const String route = "PatientAppointmentsScreen";
  const PatientAppointmentsScreen({super.key});

  @override
  State<PatientAppointmentsScreen> createState() =>
      _PatientAppointmentsScreenState();
}

class _PatientAppointmentsScreenState extends State<PatientAppointmentsScreen> {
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
        backgroundColor: const Color(0xFFF4F6F8),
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
          title: Text(l10n.myAppointments, style: AppStyles.semi20white),
        ),
        body: BlocBuilder<AppointmentCubit, AppointmentState>(
          builder: (context, state) {
            if (state is AppointmentLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state is AppointmentSuccess) {
              if (state.appointments.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.event_note,
                          size: 80, color: Colors.grey.shade300),
                      const SizedBox(height: 14),
                      Text(l10n.noAppointments,
                          style: const TextStyle(color: Colors.grey)),
                      const SizedBox(height: 6),
                      Text(l10n.bookNewAppointment,
                          style: const TextStyle(color: Colors.grey)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
                itemCount: state.appointments.length,
                itemBuilder: (context, index) {
                  final apt = state.appointments[index];
                  final card = _buildAppointmentCard(apt);

                  return Dismissible(
                    key: Key(apt.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: AlignmentDirectional.centerEnd,
                      padding: const EdgeInsetsDirectional.only(end: 20),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(20)),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.delete, color: Colors.white),
                          Text(l10n.delete,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 11)),
                        ],
                      ),
                    ),
                    confirmDismiss: (_) async {
                      bool confirm = false;
                      await showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(l10n.delete),
                          content:
                          Text(l10n.doyouwanttodeletethisappointment),
                          actions: [
                            TextButton(
                                onPressed: () {
                                  confirm = false;
                                  Navigator.pop(ctx);
                                },
                                child: Text(l10n.cancel)),
                            ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red),
                                onPressed: () {
                                  confirm = true;
                                  Navigator.pop(ctx);
                                },
                                child: Text(l10n.delete,
                                    style: const TextStyle(
                                        color: Colors.white))),
                          ],
                        ),
                      );
                      return confirm;
                    },
                    onDismissed: (_) {
                      context
                          .read<AppointmentCubit>()
                          .deleteAppointment(apt.id);
                    },
                    child: card,
                  );
                },
              );
            }
            return const SizedBox();
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: "patient_appointments_fab",
          backgroundColor: AppColors.greenColor,
          onPressed: () async {
            await Navigator.pushNamed(context, DoctorsListScreen.route);
            if (context.mounted) {
              context.read<AppointmentCubit>().getPatientAppointments();
            }
          },
          icon: const Icon(Icons.add, color: Colors.white),
          label: Text(l10n.bookAppointment,
              style: const TextStyle(color: Colors.white)),
        ),
      ),
    );
  }

  Widget _pill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.grey.shade700),
          const SizedBox(width: 5),
          Text(text,
              style: TextStyle(
                  color: Colors.grey.shade800,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildAppointmentCard(AppointmentModel apt) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: apt.statusColor.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.greenColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.medical_services_outlined,
                    color: AppColors.greenColor, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'د. ${apt.doctorName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      apt.doctorSpecialization,
                      style: TextStyle(
                          color: AppColors.greenColor,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: apt.statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  apt.statusAr,
                  style: TextStyle(
                    color: apt.statusColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _pill(Icons.calendar_today_outlined, formatDateAr(apt.date)),
              _pill(Icons.access_time, formatTimeAr(apt.time)),
            ],
          ),

          // العيادة: الاسم والعنوان
          _ClinicInfo(apt: apt),

          if (apt.consultationFee > 0) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.payments_outlined,
                    size: 16, color: AppColors.greenColor),
                const SizedBox(width: 6),
                Text(
                  'سعر الكشف: ${apt.consultationFee.toStringAsFixed(0)} جنيه',
                  style: TextStyle(
                      color: AppColors.greenColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 13),
                ),
              ],
            ),
          ],

          if (apt.notes?.isNotEmpty == true) ...[
            const SizedBox(height: 10),
            Text("ملاحظات: ${apt.notes}",
                style: const TextStyle(color: Colors.grey, fontSize: 12.5)),
          ],

          if (apt.status == 'pending' || apt.status == 'confirmed') ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: apt.preExamSummary != null
                      ? Colors.teal.shade700
                      : AppColors.blueColor,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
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
                  size: 18,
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
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => context
                    .read<AppointmentCubit>()
                    .cancelAppointment(apt.id),
                child: Text(l10n.cancelappointment,
                    style: const TextStyle(color: Colors.red)),
              ),
            ),
          ],

          if (apt.status == 'completed' || apt.status == 'cancelled') ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(Icons.swipe_left,
                    size: 14, color: Colors.grey.shade400),
                const SizedBox(width: 4),
                Text(l10n.swipeToDelete,
                    style: TextStyle(
                        color: Colors.grey.shade400, fontSize: 11)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// اسم العيادة وعنوانها على كارت الحجز.
/// حجوزات عيادات الدكتور المستقل بتقرا العنوان من doctorClinics (كاش لكل عيادة)،
/// وحجوزات المؤسسات بتعرض اسم الفرع والعيادة من الحجز نفسه.
class _ClinicInfo extends StatelessWidget {
  final AppointmentModel apt;
  const _ClinicInfo({required this.apt});

  static final Map<String, Future<DocumentSnapshot<Map<String, dynamic>>>>
  _cache = {};

  Future<DocumentSnapshot<Map<String, dynamic>>> _load(String id) {
    return _cache.putIfAbsent(
      id,
          () =>
          FirebaseFirestore.instance.collection('doctorClinics').doc(id).get(),
    );
  }

  Widget _box(String name, String address) {
    if (name.isEmpty && address.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F8FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.blueColor.withValues(alpha: 0.15)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.local_hospital_outlined,
              size: 18, color: AppColors.blueColor),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (name.isNotEmpty)
                  Text(name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 13.5)),
                if (address.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(address,
                      style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 12.5,
                          height: 1.35)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final clinicId = apt.clinicId ?? '';
    final clinicName = (apt.clinicName ?? '').trim();
    final isOrg = (apt.organizationId ?? '').isNotEmpty;

    if (clinicId.isEmpty && clinicName.isEmpty) {
      return const SizedBox.shrink();
    }

    if (isOrg || clinicId.isEmpty) {
      final label = [apt.branchName ?? '', clinicName]
          .where((s) => s.trim().isNotEmpty)
          .join(' — ');
      return _box(label, '');
    }

    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: _load(clinicId),
      builder: (context, snap) {
        final data = snap.data?.data();
        final address = data == null
            ? ''
            : [data['area'], data['governorate'], data['address']]
            .whereType<String>()
            .where((s) => s.trim().isNotEmpty)
            .join(' - ');
        final name = clinicName.isNotEmpty
            ? clinicName
            : (data?['name'] ?? '').toString();
        return _box(name, address);
      },
    );
  }
}