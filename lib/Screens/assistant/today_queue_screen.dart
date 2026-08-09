import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/assistant/model/assistnt_model.dart';
import 'package:shafy/features/assistant/view_model/assistant_cupit.dart';
import '../../utils/Colors.dart';
import '../../utils/app_Styles.dart';
import '../../utils/dialog_utils.dart';

class TodayQueueScreen extends StatefulWidget {
  static const String route = "TodayQueueScreen";
  const TodayQueueScreen({super.key});

  @override
  State<TodayQueueScreen> createState() =>
      _TodayQueueScreenState();
}

class _TodayQueueScreenState extends State<TodayQueueScreen> {
  late String doctorId;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      doctorId =
      ModalRoute.of(context)!.settings.arguments as String;
      context.read<AssistantCubit>().getTodayQueue(doctorId);
    }
  }

  String get _today {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString()
        .padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  void _showAddPatientDialog() {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("إضافة مريض يدوياً",
            textAlign: TextAlign.right),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              textAlign: TextAlign.right,
              decoration: InputDecoration(
                labelText: "اسم المريض",
                prefixIcon: Icon(Icons.person_outline),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
            SizedBox(height: 12),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              textAlign: TextAlign.right,
              decoration: InputDecoration(
                labelText: "رقم المحمول",
                prefixIcon: Icon(Icons.phone_outlined),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("إلغاء")),
          ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.blueColor),
              onPressed: () {
                if (nameController.text.isEmpty) return;
                context.read<AssistantCubit>().addToQueue(
                  doctorId: doctorId,
                  patientName: nameController.text.trim(),
                  patientPhone: phoneController.text.trim(),
                );
                Navigator.pop(context);
              },
              child: Text("إضافة",
                  style: TextStyle(color: Colors.white))),
        ],
      ),
    );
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
              Text("Today's Queue",
                  style: AppStyles.semi20white),
              Text("قائمة الانتظار اليوم",
                  style: AppStyles.w800white),
            ],
          ),
          actions: [
            IconButton(
              onPressed: () => context
                  .read<AssistantCubit>()
                  .getTodayQueue(doctorId),
              icon: Icon(Icons.refresh, color: Colors.white),
            ),
          ],
        ),
        body: BlocBuilder<AssistantCubit, AssistantState>(
          builder: (context, state) {
            if (state is AssistantLoading) {
              return Center(child: CircularProgressIndicator());
            }

            if (state is AssistantError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline,
                        size: 48, color: Colors.red.shade300),
                    SizedBox(height: 16),
                    Text(state.message,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey)),
                    SizedBox(height: 16),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.blueColor),
                      onPressed: () => context
                          .read<AssistantCubit>()
                          .getTodayQueue(doctorId),
                      icon: Icon(Icons.refresh,
                          color: Colors.white),
                      label: Text("إعادة المحاولة",
                          style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              );
            }

            if (state is QueueLoaded) {
              final waiting = state.queue
                  .where((q) => q.status == 'waiting').length;
              final inConsult = state.queue
                  .where((q) =>
              q.status == 'in_consultation').length;
              final done = state.queue
                  .where((q) => q.status == 'done').length;

              return Column(
                children: [
                  // Stats Bar
                  Container(
                    color: Colors.white,
                    padding: EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceAround,
                      children: [
                        _statChip("في الانتظار",
                            waiting, Colors.orange),
                        _statChip("يُكشف عليه",
                            inConsult, AppColors.blueColor),
                        _statChip("انتهى",
                            done, Colors.green),
                        _statChip("الإجمالي",
                            state.queue.length, Colors.grey),
                      ],
                    ),
                  ),

                  Expanded(
                    child: state.queue.isEmpty
                        ? Center(
                      child: Column(
                        mainAxisAlignment:
                        MainAxisAlignment.center,
                        children: [
                          Icon(Icons.queue_outlined,
                              size: 60,
                              color: Colors.grey.shade300),
                          SizedBox(height: 16),
                          Text("لا يوجد مرضى اليوم",
                              style: TextStyle(
                                  color: Colors.grey)),
                          SizedBox(height: 8),
                          Text("اضغط + لإضافة مريض",
                              style: TextStyle(
                                  color: Colors.grey)),
                        ],
                      ),
                    )
                        : ListView.builder(
                      padding: EdgeInsets.all(16),
                      itemCount: state.queue.length,
                      itemBuilder: (_, i) {
                        final patient = state.queue[i];
                        final canDelete =
                            patient.status == 'done' ||
                                patient.status == 'absent';

                        final card = _QueueCard(
                          patient: patient,
                          doctorId: doctorId,
                        );

                        if (!canDelete) return card;

                        // ← Dismissible للمحذوفين
                        return Dismissible(
                          key: Key(patient.id),
                          direction:
                          DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: EdgeInsets.only(
                                right: 16),
                            margin: EdgeInsets.only(
                                bottom: 10),
                            decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius:
                                BorderRadius.circular(14)),
                            child: Column(
                              mainAxisAlignment:
                              MainAxisAlignment.center,
                              children: [
                                Icon(Icons.delete,
                                    color: Colors.white),
                                Text("حذف",
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11)),
                              ],
                            ),
                          ),
                          onDismissed: (_) {
                            context.read<AssistantCubit>()
                                .removeFromQueue(
                                patient.id, doctorId);
                          },
                          child: card,
                        );
                      },
                    ),
                  ),
                ],
              );
            }
            return SizedBox();
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: "queue_fab",
          backgroundColor: AppColors.blueColor,
          onPressed: _showAddPatientDialog,
          icon: Icon(Icons.person_add_outlined,
              color: Colors.white),
          label: Text("إضافة مريض",
              style: TextStyle(color: Colors.white)),
        ),
      ),
    );
  }

  Widget _statChip(String label, int count, Color color) {
    return Column(
      children: [
        Text('$count',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            )),
        Text(label,
            style: TextStyle(
                color: Colors.grey, fontSize: 11)),
      ],
    );
  }
}

class _QueueCard extends StatelessWidget {
  final QueueModel patient;
  final String doctorId;
  const _QueueCard({
    required this.patient,
    required this.doctorId,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: patient.statusColor.withOpacity(0.4),
            width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: patient.statusColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text('${patient.orderNumber}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: patient.statusColor,
                  )),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(patient.patientName,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    )),
                if (patient.patientPhone.isNotEmpty)
                  Text(patient.patientPhone,
                      style: TextStyle(
                          color: Colors.grey, fontSize: 12)),
                Row(
                  children: [
                    Icon(patient.statusIcon,
                        size: 12,
                        color: patient.statusColor),
                    SizedBox(width: 4),
                    Text(patient.statusAr,
                        style: TextStyle(
                          color: patient.statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        )),
                    if (patient.isManual) ...[
                      SizedBox(width: 8),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius:
                            BorderRadius.circular(4)),
                        child: Text("يدوي",
                            style: TextStyle(
                              color: Colors.orange,
                              fontSize: 10,
                            )),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          _buildActionButton(context),
        ],
      ),
    );
  }

  Widget _buildActionButton(BuildContext context) {
    if (patient.status == 'done' ||
        patient.status == 'absent') {
      return Row(
        children: [
          Icon(Icons.swipe_left,
              color: Colors.grey.shade300, size: 16),
          SizedBox(width: 2),
          Text("سحب للحذف",
              style: TextStyle(
                  color: Colors.grey.shade300, fontSize: 9)),
        ],
      );
    }

    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, color: Colors.grey),
      onSelected: (value) {
        context.read<AssistantCubit>().updateQueueStatus(
          queueId: patient.id,
          status: value,
          doctorId: doctorId,
        );
      },
      itemBuilder: (_) {
        final items = <PopupMenuItem<String>>[];
        if (patient.status == 'waiting') {
          items.add(PopupMenuItem(
            value: 'in_consultation',
            child: Row(children: [
              Icon(Icons.medical_services_outlined,
                  color: AppColors.blueColor, size: 18),
              SizedBox(width: 8),
              Text("بدأ الكشف"),
            ]),
          ));
          items.add(PopupMenuItem(
            value: 'absent',
            child: Row(children: [
              Icon(Icons.cancel_outlined,
                  color: Colors.red, size: 18),
              SizedBox(width: 8),
              Text("لم يحضر"),
            ]),
          ));
        }
        if (patient.status == 'in_consultation') {
          items.add(PopupMenuItem(
            value: 'done',
            child: Row(children: [
              Icon(Icons.check_circle_outline,
                  color: Colors.green, size: 18),
              SizedBox(width: 8),
              Text("انتهى الكشف"),
            ]),
          ));
        }
        return items;
      },
    );
  }
}