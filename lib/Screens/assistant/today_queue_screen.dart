import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/assistant/model/assistnt_model.dart';
import 'package:shafy/features/assistant/view_model/assistant_cupit.dart';
import 'package:shafy/features/clinics/model/doctor_clinic_model.dart';
import 'package:shafy/features/clinics/view_model/clinics_cubit.dart'
    show fetchDoctorClinics, fetchMyClinicScope;
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/features/view_model/record_model.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/drug_database_helper.dart';
import 'package:shafy/utils/prescription_print_helper.dart';
import 'package:shafy/widget/custom_elevated_button.dart';
import 'package:shafy/widget/custom_text_field.dart';
import 'package:shafy/widget/generic_search_field.dart';
import '../../utils/Colors.dart';
import '../../utils/app_Styles.dart';

class TodayQueueScreen extends StatefulWidget {
  static const String route = "TodayQueueScreen";
  const TodayQueueScreen({super.key});

  @override
  State<TodayQueueScreen> createState() =>
      _TodayQueueScreenState();
}

class _TodayQueueScreenState extends State<TodayQueueScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'TodayQueueScreen',
      screenClass: 'TodayQueueScreen',
    );
  }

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

  Future<void> _showAddPatientDialog() async {
    final scope = await fetchMyClinicScope();
    var clinics = await fetchDoctorClinics(doctorId);
    if (scope.isNotEmpty) {
      clinics = clinics.where((c) => scope.contains(c.id)).toList();
    }
    if (!mounted) return;

    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    DoctorClinicModel? selected = clinics.isNotEmpty ? clinics.first : null;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text("إضافة مريض يدوياً", textAlign: TextAlign.right),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (clinics.length > 1) ...[
                DropdownButtonFormField<DoctorClinicModel>(
                  value: selected,
                  decoration: InputDecoration(
                    labelText: "العيادة",
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                  ),
                  items: clinics
                      .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                      .toList(),
                  onChanged: (v) => setD(() => selected = v),
                ),
                AppSpacing.hMD,
              ],
              TextField(
                controller: nameController,
                keyboardType: TextInputType.name,
                textAlign: TextAlign.right,
                decoration: InputDecoration(
                  labelText: "اسم المريض",
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                ),
              ),
              AppSpacing.hMD,
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                textAlign: TextAlign.right,
                decoration: InputDecoration(
                  labelText: "رقم المحمول",
                  prefixIcon: Icon(Icons.phone_outlined),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: Text("إلغاء")),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.blueColor),
              onPressed: () {
                if (nameController.text.isEmpty) return;
                context.read<AssistantCubit>().addToQueue(
                      doctorId: doctorId,
                      patientName: nameController.text.trim(),
                      patientPhone: phoneController.text.trim(),
                      clinic: selected,
                    );
                Navigator.pop(ctx);
              },
              child: Text("إضافة", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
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
                        horizontal: AppSizes.spaceLG, vertical: AppSizes.spaceMD),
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
                          AppSpacing.hLG,
                          Text("لا يوجد مرضى اليوم",
                              style: TextStyle(
                                  color: Colors.grey)),
                          AppSpacing.hSM,
                          Text("اضغط + لإضافة مريض",
                              style: TextStyle(
                                  color: Colors.grey)),
                        ],
                      ),
                    )
                        : ListView.builder(
                      padding: AppSpacing.cardPadding,
                      itemCount: state.queue.length,
                      itemBuilder: (_, i) {
                        final patient = state.queue[i];

                        final card = _QueueCard(
                          patient: patient,
                          doctorId: doctorId,
                        );

                        // ← Dismissible للمحذوفين
                        return Dismissible(
                          key: Key(patient.id),
                          direction:
                          DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: EdgeInsets.only(
                                right: AppSizes.spaceLG),
                            margin: EdgeInsets.only(
                                bottom: AppSizes.spaceMD),
                            decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius:
                                BorderRadius.circular(AppSizes.radiusLG)),
                            child: Column(
                              mainAxisAlignment:
                              MainAxisAlignment.center,
                              children: [
                                Icon(Icons.delete,
                                    color: Colors.white),
                                Text("حذف",
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: AppSizes.xs)),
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
              fontSize: AppSizes.xl2,
              fontWeight: FontWeight.bold,
              color: color,
            )),
        Text(label,
            style: TextStyle(
                color: Colors.grey, fontSize: AppSizes.xs)),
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
      margin: EdgeInsets.only(bottom: AppSizes.spaceMD),
      padding: AppSpacing.cardPaddingSM,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
        border: Border.all(
            color: patient.statusColor.withOpacity(0.4),
            width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: AppSizes.avatarMD, height: AppSizes.avatarMD,
            decoration: BoxDecoration(
              color: patient.statusColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text('${patient.orderNumber}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: AppSizes.lg,
                    color: patient.statusColor,
                  )),
            ),
          ),
          AppSpacing.wMD,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    patient.patientName,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: AppSizes.md,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                ),
                if (patient.patientPhone.isNotEmpty)
                  Text(
                      patient.patientPhone,
                      style: TextStyle(
                          color: Colors.grey, fontSize: AppSizes.sm),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                  ),
                if (patient.clinicName != null && patient.clinicName!.isNotEmpty)
                  Text(patient.clinicName!,
                      style: TextStyle(
                          color: Colors.grey.shade600, fontSize: AppSizes.xs)),
                Row(
                  children: [
                    Icon(patient.statusIcon,
                        size: AppSizes.sm,
                        color: patient.statusColor),
                    AppSpacing.wXS,
                    Text(patient.statusAr,
                        style: TextStyle(
                          color: patient.statusColor,
                          fontSize: AppSizes.xs,
                          fontWeight: FontWeight.bold,
                        )),
                    if (patient.isManual) ...[
                      AppSpacing.wSM,
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: AppSizes.spaceXS, vertical: 1),
                        decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius:
                            BorderRadius.circular(AppSizes.radiusSM)),
                        child: Text("يدوي",
                            style: TextStyle(
                              color: Colors.orange,
                              fontSize: AppSizes.xs,
                            )),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 90),
            child: Wrap(
              spacing: 0,
              runSpacing: 0,
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Prescription Button for Manual Patients (Doctor only)
                if (patient.isManual)
                  Builder(
                    builder: (ctx) {
                      final authCubit = context.read<AuthCubit>();
                      final user = authCubit.currentUser;
                      if (user?.role == 'doctor') {
                        return IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                          tooltip: 'كتابة وطباعة روشتة',
                          icon: const Icon(Icons.medical_services_outlined, color: AppColors.greenColor, size: 20),
                          onPressed: () {
                            Future.delayed(const Duration(milliseconds: 150), () {
                              if (context.mounted) {
                                showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  backgroundColor: Colors.grey.shade100,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusXL)),
                                  ),
                                  builder: (_) => _QueuePrescriptionBottomSheet(
                                    patientName: patient.patientName,
                                    doctorId: doctorId,
                                    doctorName: user?.name ?? '',
                                    doctorSpecialization: user?.specialization ?? '',
                                  ),
                                );
                              }
                            });
                          },
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                _buildActionButton(context),
              ],
            ),
          ),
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

class _QueuePrescriptionBottomSheet extends StatefulWidget {
  final String patientName;
  final String doctorId;
  final String doctorName;
  final String doctorSpecialization;

  const _QueuePrescriptionBottomSheet({
    required this.patientName,
    required this.doctorId,
    required this.doctorName,
    required this.doctorSpecialization,
  });

  @override
  State<_QueuePrescriptionBottomSheet> createState() => _QueuePrescriptionBottomSheetState();
}

class _QueuePrescriptionBottomSheetState extends State<_QueuePrescriptionBottomSheet> {
  late final TextEditingController patientNameController;
  final diagnosisController = TextEditingController();
  final notesController = TextEditingController();
  final _followUpController = TextEditingController();
  bool _hasFollowUp = false;
  int _followUpDays = 7;

  bool _hasWoundCare = false;
  int _woundChangeDays = 1;
  final _woundCareInstructionsController = TextEditingController();

  final List<TextEditingController> _testControllers = [];
  final List<TextEditingController> _scanControllers = [];

  final List<Map<String, TextEditingController>> medicines = [
    {
      'name': TextEditingController(),
      'dose': TextEditingController(),
      'timing': TextEditingController(),
      'duration': TextEditingController(),
      'instructions': TextEditingController(),
    }
  ];

  @override
  void initState() {
    super.initState();
    patientNameController = TextEditingController(text: widget.patientName);
  }

  @override
  void dispose() {
    patientNameController.dispose();
    diagnosisController.dispose();
    notesController.dispose();
    _followUpController.dispose();
    _woundCareInstructionsController.dispose();
    for (var m in medicines) {
      m.values.forEach((c) => c.dispose());
    }
    for (var c in _testControllers) {
      c.dispose();
    }
    for (var c in _scanControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void addMedicine() {
    setState(() {
      medicines.add({
        'name': TextEditingController(),
        'dose': TextEditingController(),
        'timing': TextEditingController(),
        'duration': TextEditingController(),
        'instructions': TextEditingController(),
      });
    });
  }

  void removeMedicine(int index) {
    setState(() => medicines.removeAt(index));
  }

  Widget _sectionTitle(String title, IconData icon, Color color, VoidCallback onAdd) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Icon(icon, color: color, size: AppSizes.iconSM),
              AppSpacing.wSM,
              Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.md)),
            ],
          ),
        ),
        IconButton(
          onPressed: onAdd,
          icon: Icon(Icons.add_circle_outline, color: AppColors.greenColor),
        ),
      ],
    );
  }

  Widget _dynamicSearchField(
    TextEditingController controller, 
    String hint, 
    IconData icon,
    Future<List<Map<String, dynamic>>> Function(String) searchFn,
    VoidCallback onRemove
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: GenericSearchField(
              controller: controller,
              labelText: hint,
              hintText: hint,
              prefixIcon: icon,
              searchCallback: searchFn,
              onItemSelected: (item) {
                controller.text = item['name'] ?? item['name_en'] ?? '';
              },
              itemBuilder: (item) => ListTile(
                dense: true,
                title: Text(item['name'] ?? item['name_en'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: item['category'] != null ? Text(item['category'], style: const TextStyle(fontSize: 11)) : null,
              ),
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: Icon(Icons.remove_circle_outline, color: Colors.red.shade300),
          ),
        ],
      ),
    );
  }

  Widget _emptyPlaceholder(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Center(
        child: Text(text, style: TextStyle(color: Colors.grey, fontSize: AppSizes.sm)),
      ),
    );
  }

  Widget _dayChip(String label, int days) {
    final selected = _followUpDays == days;
    return GestureDetector(
      onTap: () => setState(() => _followUpDays = days),
      child: Container(
        margin: EdgeInsets.only(right: AppSizes.spaceXS),
        padding: EdgeInsets.symmetric(
            horizontal: AppSizes.spaceMD,
            vertical: AppSizes.spaceXS),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.blueColor : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(AppSizes.radiusXXL),
          border: Border.all(
              color: selected
                  ? AppColors.blueColor : Colors.grey.shade300),
        ),
        child: Text(label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.grey,
              fontSize: AppSizes.sm,
              fontWeight: selected
                  ? FontWeight.bold : FontWeight.normal,
            )),
      ),
    );
  }

  Widget _woundDayChip(String label, int days) {
    final selected = _woundChangeDays == days;
    return GestureDetector(
      onTap: () => setState(() => _woundChangeDays = days),
      child: Container(
        margin: EdgeInsets.only(right: AppSizes.spaceXS),
        padding: EdgeInsets.symmetric(
            horizontal: AppSizes.spaceMD,
            vertical: AppSizes.spaceXS),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.greenColor : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(AppSizes.radiusXXL),
          border: Border.all(
              color: selected
                  ? AppColors.greenColor : Colors.grey.shade300),
        ),
        child: Text(label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.grey,
              fontSize: AppSizes.sm,
              fontWeight: selected
                  ? FontWeight.bold : FontWeight.normal,
            )),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (_, controller) => Column(
        children: [
          Center(
            child: Container(
              margin: EdgeInsets.only(top: AppSizes.spaceMD, bottom: AppSizes.spaceSM),
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSizes.spaceLG),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("كتابة وطباعة روشتة", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close),
                ),
              ],
            ),
          ),
          Divider(),
          Expanded(
            child: ListView(
              controller: controller,
              padding: EdgeInsets.fromLTRB(
                AppSizes.spaceLG,
                AppSizes.spaceLG,
                AppSizes.spaceLG,
                AppSizes.spaceLG + MediaQuery.of(context).viewInsets.bottom,
              ),
              children: [
                CustomTextField(
                  controller: patientNameController,
                  labelText: "اسم المريض",
                  hintText: "اسم المريض...",
                  prefixIcon: Icon(Icons.person_outline, color: AppColors.greyColor),
                  labelStyle: TextStyle(color: AppColors.greyColor),
                ),
                AppSpacing.hMD,
                CustomTextField(
                  controller: diagnosisController,
                  labelText: "التشخيص (Diagnosis)",
                  hintText: "أدخل التشخيص...",
                  maxLines: 3,
                  prefixIcon: Icon(Icons.description_outlined, color: AppColors.greyColor),
                  labelStyle: TextStyle(color: AppColors.greyColor),
                ),
                AppSpacing.hMD,
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text("الأدوية (Medications)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.md)),
                    ),
                    Flexible(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.greenColor),
                        onPressed: addMedicine,
                        icon: Icon(Icons.add, color: Colors.white, size: AppSizes.iconSM),
                        label: Text("إضافة دواء", style: TextStyle(color: Colors.white, fontSize: 12)),
                      ),
                    ),
                  ],
                ),
                AppSpacing.hSM,
                ...medicines.asMap().entries.map((entry) {
                  final index = entry.key;
                  final med = entry.value;
                  return Container(
                    margin: EdgeInsets.only(bottom: 12),
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("دواء ${index + 1}", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                            if (medicines.length > 1)
                              InkWell(
                                onTap: () => removeMedicine(index),
                                child: Icon(Icons.delete_outline, color: Colors.red, size: AppSizes.iconMD),
                              ),
                          ],
                        ),
                        AppSpacing.hSM,
                        GenericSearchField(
                          controller: med['name']!,
                          labelText: "اسم الدواء",
                          hintText: "e.g., Paracetamol",
                          prefixIcon: Icons.medication_outlined,
                          searchCallback: DrugDatabaseHelper.searchDrugs,
                          onItemSelected: (drug) {
                            setState(() {
                              med['name']!.text = drug['name_en'];
                            });
                          },
                          itemBuilder: (drug) => ListTile(
                            dense: true,
                            title: Text(drug['name_en'], style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text("${drug['scientific_name']} | ${drug['manufacturer']}", 
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                        AppSpacing.hSM,
                        Row(
                          children: [
                            Expanded(
                              child: CustomTextField(
                                controller: med['dose'],
                                hintText: "500mg",
                                labelText: "الجرعة",
                                labelStyle: TextStyle(color: AppColors.greyColor),
                              ),
                            ),
                            AppSpacing.wSM,
                            Expanded(
                              child: CustomTextField(
                                controller: med['timing'],
                                hintText: "3 مرات",
                                labelText: "عدد المرات",
                                labelStyle: TextStyle(color: AppColors.greyColor),
                              ),
                            ),
                          ],
                        ),
                        AppSpacing.hSM,
                        CustomTextField(
                          controller: med['duration'],
                          hintText: "7 أيام",
                          labelText: "المدة",
                          labelStyle: TextStyle(color: AppColors.greyColor),
                        ),
                        AppSpacing.hSM,
                        CustomTextField(
                          controller: med['instructions'],
                          hintText: "بعد الأكل / قبل الأكل",
                          labelText: "تعليمات الدواء",
                          labelStyle: TextStyle(color: AppColors.greyColor),
                        ),
                      ],
                    ),
                  );
                }),
                AppSpacing.hMD,

                // Required Tests
                _sectionTitle("Required Tests / تحاليل مطلوبة", Icons.biotech_outlined, AppColors.blueColor, () {
                  setState(() => _testControllers.add(TextEditingController()));
                }),
                AppSpacing.hSM,
                ...List.generate(_testControllers.length, (index) => _dynamicSearchField(
                    _testControllers[index], 
                    "اسم التحليل (مثال: CBC)", 
                    Icons.biotech_outlined,
                    DrugDatabaseHelper.searchLabs,
                    () {
                      setState(() => _testControllers.removeAt(index));
                    })),
                if (_testControllers.isEmpty) _emptyPlaceholder("لا يوجد تحاليل مطلوبة"),
                AppSpacing.hLG,

                // Required Scans
                _sectionTitle("Required Scans / أشعة مطلوبة", Icons.image_search_outlined, AppColors.blueColor, () {
                  setState(() => _scanControllers.add(TextEditingController()));
                }),
                AppSpacing.hSM,
                ...List.generate(_scanControllers.length, (index) => _dynamicSearchField(
                    _scanControllers[index], 
                    "اسم الأشعة (مثال: أشعة مقطعية على العظام)",
                    Icons.image_search_outlined,
                    DrugDatabaseHelper.searchRadiology,
                    () {
                      setState(() => _scanControllers.removeAt(index));
                    })),
                if (_scanControllers.isEmpty) _emptyPlaceholder("لا يوجد أشعة مطلوبة"),
                AppSpacing.hLG,

                // Wound Care
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.healing_outlined, color: AppColors.greenColor, size: AppSizes.iconSM),
                              AppSpacing.wSM,
                              Text("Wound Care / العناية بالجرح", style: TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                          Switch(
                            value: _hasWoundCare,
                            activeColor: AppColors.greenColor,
                            onChanged: (v) => setState(() => _hasWoundCare = v),
                          ),
                        ],
                      ),
                      if (_hasWoundCare) ...[
                        AppSpacing.hMD,
                        Text("تغيير الضمادة كل:", style: TextStyle(fontSize: 13, color: Colors.grey)),
                        AppSpacing.hSM,
                        Row(
                          children: [
                            _woundDayChip("يومياً", 1),
                            _woundDayChip("يومين", 2),
                            _woundDayChip("3 أيام", 3),
                            _woundDayChip("أسبوع", 7),
                          ],
                        ),
                        AppSpacing.hMD,
                        CustomTextField(
                          controller: _woundCareInstructionsController,
                          hintText: "تعليمات العناية بالجرح...",
                          labelText: "التعليمات",
                          maxLines: 2,
                          labelStyle: TextStyle(color: AppColors.greyColor),
                        ),
                      ],
                    ],
                  ),
                ),
                AppSpacing.hLG,

                // Follow-up
                Container(
                  padding: EdgeInsets.all(AppSizes.spaceLG),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("موعد المراجعة", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Switch(
                            value: _hasFollowUp,
                            activeColor: AppColors.blueColor,
                            onChanged: (v) => setState(() => _hasFollowUp = v),
                          ),
                        ],
                      ),
                      if (_hasFollowUp) ...[
                        AppSpacing.hMD,
                        Text("راجعني بعد:", style: TextStyle(fontSize: 13, color: Colors.grey)),
                        AppSpacing.hSM,
                        Row(
                          children: [
                            _dayChip("3 أيام", 3),
                            _dayChip("أسبوع", 7),
                            _dayChip("أسبوعين", 14),
                            _dayChip("شهر", 30),
                          ],
                        ),
                        AppSpacing.hSM,
                        TextField(
                          controller: _followUpController,
                          keyboardType: TextInputType.text,
                          decoration: InputDecoration(
                            hintText: "ملاحظات للمراجعة...",
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                AppSpacing.hLG,

                CustomTextField(
                  controller: notesController,
                  labelText: "ملاحظات الطبيب",
                  hintText: "ملاحظات إضافية...",
                  maxLines: 2,
                  keyboardType: TextInputType.multiline,
                  labelStyle: TextStyle(color: AppColors.greyColor),
                ),
                AppSpacing.hLG,
                CustomElevatedButton(
                  text: "🖨️ طباعة الروشتة",
                  backgroundColor: AppColors.blueColor,
                  onbuttonClicked: () {
                    if (patientNameController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("من فضلك ادخل اسم المريض"), backgroundColor: Colors.red),
                      );
                      return;
                    }
                    if (diagnosisController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("من فضلك ادخل التشخيص"), backgroundColor: Colors.red),
                      );
                      return;
                    }

                    final medicinesList = medicines.map((m) => {
                      'name': m['name']!.text,
                      'dose': m['dose']!.text,
                      'timing': m['timing']!.text,
                      'duration': m['duration']!.text,
                      'instructions': m['instructions']!.text,
                    }).toList();

                    final tests = _testControllers.map((c) => c.text).where((t) => t.isNotEmpty).toList();
                    final scans = _scanControllers.map((c) => c.text).where((s) => s.isNotEmpty).toList();

                    final tempRecord = RecordModel(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      patientId: 'queue_patient',
                      patientName: patientNameController.text.trim(),
                      doctorId: widget.doctorId,
                      doctorName: widget.doctorName,
                      doctorSpecialization: widget.doctorSpecialization,
                      diagnosis: diagnosisController.text,
                      notes: notesController.text,
                      status: 'accepted',
                      date: DateTime.now(),
                      medicines: medicinesList,
                      requiredTests: tests,
                      requiredScans: scans,
                      hasWoundCare: _hasWoundCare,
                      woundChangeDays: _woundChangeDays,
                      woundCareInstructions: _woundCareInstructionsController.text,
                      hasFollowUp: _hasFollowUp,
                      followUpDays: _followUpDays,
                      followUpNotes: _followUpController.text,
                    );

                    Navigator.pop(context);
                    PrescriptionPrintHelper.printPrescription(context, tempRecord);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}