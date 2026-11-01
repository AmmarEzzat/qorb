import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/appointments/widgets/pre_exam_summary_card.dart';
import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/app_Styles.dart';
import '../../../WritePrescription/WritePrescriptionScreen.dart';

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
  bool _canManage = true;
  String? _doctorId;
  bool _initialized = false;
  List<AppointmentModel> _lastAppointments = [];

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'DoctorAppointmentsScreen',
      screenClass: 'DoctorAppointmentsScreen',
    );
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)?.settings.arguments;

      // ← استقبل الـ args بالشكل الجديد
      if (args is Map) {
        _doctorId = args['doctorId']?.toString();
        _canManage = args['canManage'] ?? false;
      } else if (args is String) {
        _doctorId = args;
        _canManage = false; // ← لو جاي String معناه أسيستنت
      } else {
        // ← لو مفيش args معناه الدكتور نفسه
        _doctorId = null;
        _canManage = true;
      }

      _loadAppointments();
    }
  }

  void _loadAppointments() {
    final cubit = context.read<AppointmentCubit>();
    if (_doctorId != null) {
      cubit.getDoctorAppointmentsForAssistant(_doctorId!);
    } else {
      cubit.getDoctorAppointments();
    }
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
              if (_lastAppointments.isNotEmpty) {
                return _buildTabBarView(_lastAppointments);
              }
              return Center(child: CircularProgressIndicator());
            }

            if (state is AppointmentSuccess) {
              _lastAppointments = state.appointments;
              return _buildTabBarView(state.appointments);
            }

            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.event_note,
                      size: 60, color: Colors.grey.shade300),
                  AppSpacing.hLG,
                  Text("لا يوجد مواعيد",
                      style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTabBarView(List<AppointmentModel> appointments) {
    return TabBarView(
      controller: _tabController,
      children: [
        _buildList(appointments),
        _buildList(appointments
            .where((a) => a.status == 'pending').toList()),
        _buildList(appointments
            .where((a) => a.status == 'confirmed').toList()),
        _buildList(appointments
            .where((a) => a.status == 'completed').toList()),
      ],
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
            AppSpacing.hLG,
            Text("لا يوجد مواعيد",
                style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: AppSpacing.cardPadding,
      itemCount: appointments.length,
      itemBuilder: (context, index) {
        final apt = appointments[index];
        final card = _buildAppointmentCard(apt);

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
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.delete, color: Colors.white),
                Text("حذف",
                    style: TextStyle(
                        color: Colors.white, fontSize: AppSizes.xs)),
              ],
            ),
          ),
          confirmDismiss: (_) async {
            bool confirm = false;
            await showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: Text("حذف الموعد"),
                content: Text("هل تريد حذف هذا الموعد نهائياً؟"),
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
                          style: TextStyle(color: Colors.white))),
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

  Widget _buildAppointmentCard(AppointmentModel apt) {
    return Container(
      margin: AppSpacing.cardMarginBottom,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMD),
        border: Border.all(
            color: apt.statusColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: AppSizes.avatarMD / 2,
                      backgroundColor: Colors.grey.shade200,
                      backgroundImage: apt.patientPhotoUrl != null
                          ? NetworkImage(apt.patientPhotoUrl!)
                          : null,
                      child: apt.patientPhotoUrl == null
                          ? Icon(Icons.person,
                          color: Colors.grey, size: AppSizes.iconMD)
                          : null,
                    ),
                    AppSpacing.wMD,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            apt.patientName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: AppSizes.lg,
                            ),
                          ),
                          Text(
                            "${apt.date} - ${apt.time}",
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: AppSizes.sm,
                            ),
                          ),
                          if (apt.patientPhone.isNotEmpty)
                            Row(
                              children: [
                                Icon(Icons.phone_outlined,
                                    size: AppSizes.xs,
                                    color: AppColors.blueColor),
                                AppSpacing.wXS,
                                Flexible(
                                  child: Text(
                                    apt.patientPhone,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppColors.blueColor,
                                      fontSize: AppSizes.sm,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              AppSpacing.wSM,
              Container(
                padding: EdgeInsets.symmetric(
                    horizontal: AppSizes.spaceSM, vertical: AppSizes.spaceXS),
                decoration: BoxDecoration(
                  color: apt.statusColor.withValues(alpha: 0.1),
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

          if (apt.notes?.isNotEmpty == true) ...[
            AppSpacing.hSM,
            Container(
              padding: EdgeInsets.all(AppSizes.spaceSM),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(AppSizes.radiusSM),
              ),
              child: Row(
                children: [
                  Icon(Icons.notes, size: AppSizes.sm, color: Colors.grey),
                  AppSpacing.wXS,
                  Expanded(
                    child: Text(apt.notes ?? '',
                        style: TextStyle(
                            color: Colors.grey, fontSize: AppSizes.sm)),
                  ),
                ],
              ),
            ),
          ],

          // Pre-examination summary for Doctor
          if (apt.preExamSummary != null) ...[
            AppSpacing.hSM,
            InkWell(
              onTap: () {
                PreExamSummaryCard.showSummaryDialog(
                  context,
                  summary: apt.preExamSummary!,
                  patientName: apt.patientName,
                );
              },
              borderRadius: BorderRadius.circular(AppSizes.radiusSM),
              child: Container(
                padding: EdgeInsets.all(AppSizes.spaceSM),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                  border: Border.all(color: AppColors.blueColor.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.assignment_outlined,
                        color: AppColors.blueColor, size: AppSizes.iconSM),
                    AppSpacing.wSM,
                    Expanded(
                      child: Text(
                        "ملخص قبل الكشف: ${apt.preExamSummary!.symptoms.join(', ')} (${apt.preExamSummary!.severity})",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.blueColor,
                          fontWeight: FontWeight.bold,

                          fontSize: AppSizes.sm,
                        ),
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios,
                        color: AppColors.blueColor, size: 14),
                  ],
                ),
              ),
            ),
          ],

          AppSpacing.hMD,

          if (apt.status == 'pending' && _canManage)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.greenColor,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
                    ),
                    onPressed: () => context
                        .read<AppointmentCubit>()
                        .confirmAppointment(apt.id),
                    child: Text("تأكيد ✅",
                        style: TextStyle(color: Colors.white)),
                  ),
                ),
                AppSpacing.wSM,
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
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

          if ((apt.status == 'confirmed' || apt.status == 'in_consultation' || apt.status == 'waiting' || apt.status == 'in_queue') && _canManage)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.blueColor,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
                    ),
                    onPressed: () => context
                        .read<AppointmentCubit>()
                        .completeAppointment(apt.id),
                    child: Text("إنهاء الموعد 🏁",
                        style: TextStyle(color: Colors.white)),
                  ),
                ),
                AppSpacing.wSM,
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
                    ),
                    onPressed: () => context
                        .read<AppointmentCubit>()
                        .cancelAppointment(apt.id),
                    child: Text("إلغاء الموعد ❌",
                        style: TextStyle(color: Colors.red)),
                  ),
                ),
                // زار الروشتة الإلكترونية يظهر فقط للمرضى المباشرين المسجلين على التطبيق (وليس مرضى العيادة walk-in)
                if (_doctorId == null &&
                    apt.patientId.isNotEmpty &&
                    !apt.patientId.startsWith('walk-in') &&
                    apt.patientId.length >= 20) ...[
                  AppSpacing.wSM,
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                            color: AppColors.greenColor),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
                      ),
                      onPressed: () {
                        Navigator.pushNamed(
                          context,
                          WritePrescriptionScreen.route,
                          arguments: {
                            'patientId': apt.patientId,
                            'patientName': apt.patientName,
                          },
                        );
                      },
                      icon: Icon(Icons.edit_note,
                          color: AppColors.greenColor, size: AppSizes.iconSM),
                      label: Text("روشتة",
                          style: TextStyle(
                              color: AppColors.greenColor)),
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}