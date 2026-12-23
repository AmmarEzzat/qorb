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

class TodayQueueScreen extends StatefulWidget {
  static const String route = "TodayQueueScreen";
  const TodayQueueScreen({super.key});

  @override
  State<TodayQueueScreen> createState() => _TodayQueueScreenState();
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
  List<DoctorClinicModel> _clinics = [];
  String? _selectedClinicId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)!.settings.arguments;
      if (args is Map) {
        doctorId = args['doctorId'].toString();
        final cId = args['clinicId']?.toString();
        if (cId != null && cId.isNotEmpty) {
          _selectedClinicId = cId;
        }
      } else {
        doctorId = args as String;
      }
      context.read<AssistantCubit>().getTodayQueue(doctorId);
      _loadClinics();
    }
  }

  Future<void> _loadClinics() async {
    try {
      final scope = await fetchMyClinicScope();
      var clinics = await fetchDoctorClinics(doctorId);
      if (scope.isNotEmpty) {
        clinics = clinics.where((c) => scope.contains(c.id)).toList();
      }
      if (!mounted) return;
      setState(() => _clinics = clinics);
    } catch (_) {}
  }

  Widget _buildClinicChips() {
    Widget chip(String label, String? id) {
      final selected = _selectedClinicId == id;
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: GestureDetector(
          onTap: () => setState(() => _selectedClinicId = id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? AppColors.blueColor : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? AppColors.blueColor : const Color(0xFFE2E8F0),
              ),
            ),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : const Color(0xFF475569),
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        children: [
          chip('كل العيادات', null),
          for (final c in _clinics) chip(c.name, c.id),
        ],
      ),
    );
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
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          title: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.blueColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.person_add_alt_1_rounded,
                  color: AppColors.blueColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  "إضافة مريض يدوياً",
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (clinics.length > 1) ...[
                DropdownButtonFormField<DoctorClinicModel>(
                  initialValue: selected,
                  decoration: InputDecoration(
                    labelText: "العيادة",
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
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
                  prefixIcon: Icon(Icons.person_outline, color: AppColors.blueColor),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
              ),
              AppSpacing.hMD,
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                textAlign: TextAlign.right,
                decoration: InputDecoration(
                  labelText: "رقم المحمول",
                  prefixIcon: Icon(Icons.phone_outlined, color: AppColors.blueColor),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                "إلغاء",
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.blueColor,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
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
              child: const Text(
                "إضافة",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final deepBlue = Color.lerp(AppColors.blueColor, Colors.black, 0.24)!;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.blueColor, deepBlue],
            ),
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        title: const Text(
          "قائمة الانتظار اليوم",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: IconButton(
              onPressed: () =>
                  context.read<AssistantCubit>().getTodayQueue(doctorId),
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              tooltip: 'تحديث القائمة',
            ),
          ),
        ],
      ),
      body: BlocBuilder<AssistantCubit, AssistantState>(
        builder: (context, state) {
          if (state is AssistantLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is AssistantError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.error_outline_rounded,
                        size: 36,
                        color: Colors.red.shade400,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      state.message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.blueColor,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () =>
                          context.read<AssistantCubit>().getTodayQueue(doctorId),
                      icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                      label: const Text(
                        "إعادة المحاولة",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is QueueLoaded) {
            final filteredQueue = _selectedClinicId == null
                ? state.queue
                : state.queue
                    .where((q) => q.clinicId == _selectedClinicId)
                    .toList();
            final waiting =
                filteredQueue.where((q) => q.status == 'waiting').length;
            final inConsult = filteredQueue
                .where((q) => q.status == 'in_consultation')
                .length;
            final done = filteredQueue.where((q) => q.status == 'done').length;

            return Column(
              children: [
                if (_clinics.length > 1) _buildClinicChips(),
                // Stats Summary Card
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE8EEF5)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.045),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _statChip(
                          "في الانتظار",
                          waiting,
                          const Color(0xFFF59E0B),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _statChip(
                          "يُكشف عليه",
                          inConsult,
                          AppColors.blueColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _statChip(
                          "انتهى",
                          done,
                          AppColors.greenColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _statChip(
                          "الإجمالي",
                          filteredQueue.length,
                          const Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: filteredQueue.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 74,
                                  height: 74,
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.blueColor.withValues(alpha: 0.08),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.groups_outlined,
                                    size: 38,
                                    color: AppColors.blueColor,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  "لا يوجد مرضى في قائمة اليوم",
                                  style: TextStyle(
                                    color: Color(0xFF0F172A),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  "اضغط على \"إضافة مريض\" لتسجيل مريض جديد",
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
                          itemCount: filteredQueue.length,
                          itemBuilder: (_, i) {
                            final patient = filteredQueue[i];

                            final card = _QueueCard(
                              patient: patient,
                              doctorId: doctorId,
                            );

                            // ← Dismissible للمحذوفين
                            return Dismissible(
                              key: Key(patient.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 22),
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEF4444),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.delete_outline_rounded,
                                        color: Colors.white),
                                    SizedBox(height: 2),
                                    Text(
                                      "حذف",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              onDismissed: (_) {
                                context
                                    .read<AssistantCubit>()
                                    .removeFromQueue(patient.id, doctorId);
                              },
                              child: card,
                            );
                          },
                        ),
                ),
              ],
            );
          }
          return const SizedBox();
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: "queue_fab",
        backgroundColor: AppColors.blueColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        onPressed: _showAddPatientDialog,
        icon: const Icon(Icons.person_add_outlined, color: Colors.white),
        label: const Text(
          "إضافة مريض",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _statChip(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.grey.shade700,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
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
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: patient.statusColor.withValues(alpha: 0.25),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.045),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: patient.statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                '${patient.orderNumber}',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: patient.statusColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  patient.patientName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    color: Color(0xFF0F172A),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (patient.patientPhone.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(
                        Icons.phone_outlined,
                        size: 13,
                        color: Colors.grey.shade500,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          patient.patientPhone,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
                if (patient.clinicName != null &&
                    patient.clinicName!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(
                        Icons.local_hospital_outlined,
                        size: 13,
                        color: Colors.grey.shade500,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          patient.clinicName!,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: patient.statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            patient.statusIcon,
                            size: 13,
                            color: patient.statusColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            patient.statusAr,
                            style: TextStyle(
                              color: patient.statusColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (patient.isManual)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF7ED),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(0xFFFED7AA),
                          ),
                        ),
                        child: const Text(
                          "يدوي",
                          style: TextStyle(
                            color: Color(0xFFEA580C),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 96),
            child: Wrap(
              spacing: 4,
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
                          padding: const EdgeInsets.all(6),
                          constraints: const BoxConstraints(),
                          style: IconButton.styleFrom(
                            backgroundColor:
                                AppColors.greenColor.withValues(alpha: 0.1),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          tooltip: 'كتابة وطباعة روشتة',
                          icon: Icon(
                            Icons.medical_services_outlined,
                            color: AppColors.greenColor,
                            size: 19,
                          ),
                          onPressed: () {
                            Future.delayed(const Duration(milliseconds: 150), () {
                              if (context.mounted) {
                                showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  backgroundColor: const Color(0xFFF4F7FB),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(AppSizes.radiusXL),
                                    ),
                                  ),
                                  builder: (_) => _QueuePrescriptionBottomSheet(
                                    patientName: patient.patientName,
                                    doctorId: doctorId,
                                    doctorName: user?.name ?? '',
                                    doctorSpecialization:
                                        user?.specialization ?? '',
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
    if (patient.status == 'done' || patient.status == 'absent') {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.swipe_left_rounded,
                color: Colors.grey.shade400, size: 15),
            const SizedBox(width: 2),
            Text(
              "سحب للحذف",
              style: TextStyle(color: Colors.grey.shade400, fontSize: 9.5),
            ),
          ],
        ),
      );
    }

    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert_rounded, color: Colors.grey.shade600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
              const SizedBox(width: 8),
              const Text("بدأ الكشف"),
            ]),
          ));
          items.add(const PopupMenuItem(
            value: 'absent',
            child: Row(children: [
              Icon(Icons.cancel_outlined, color: Colors.red, size: 18),
              SizedBox(width: 8),
              Text("لم يحضر"),
            ]),
          ));
        }
        if (patient.status == 'in_consultation') {
          items.add(const PopupMenuItem(
            value: 'done',
            child: Row(children: [
              Icon(Icons.check_circle_outline, color: Colors.green, size: 18),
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
  State<_QueuePrescriptionBottomSheet> createState() =>
      _QueuePrescriptionBottomSheetState();
}

class _QueuePrescriptionBottomSheetState
    extends State<_QueuePrescriptionBottomSheet> {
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
      for (final c in m.values) {
        c.dispose();
      }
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

  Widget _sectionTitle(
      String title, IconData icon, Color color, VoidCallback onAdd) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Icon(icon, color: color, size: AppSizes.iconSM),
              AppSpacing.wSM,
              Text(title,
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: AppSizes.md)),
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
    VoidCallback onRemove,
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
                title: Text(item['name'] ?? item['name_en'] ?? '',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: item['category'] != null
                    ? Text(item['category'], style: const TextStyle(fontSize: 11))
                    : null,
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EEF5)),
      ),
      child: Center(
        child: Text(text,
            style: TextStyle(color: Colors.grey.shade600, fontSize: AppSizes.sm)),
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
            horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceXS),
        decoration: BoxDecoration(
          color: selected ? AppColors.blueColor : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(AppSizes.radiusXXL),
          border: Border.all(
              color: selected ? AppColors.blueColor : Colors.grey.shade300),
        ),
        child: Text(label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.grey,
              fontSize: AppSizes.sm,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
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
            horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceXS),
        decoration: BoxDecoration(
          color: selected ? AppColors.greenColor : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(AppSizes.radiusXXL),
          border: Border.all(
              color: selected ? AppColors.greenColor : Colors.grey.shade300),
        ),
        child: Text(label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.grey,
              fontSize: AppSizes.sm,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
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
              margin: EdgeInsets.only(
                  top: AppSizes.spaceMD, bottom: AppSizes.spaceSM),
              width: 40,
              height: 4,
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
                const Text(
                  "كتابة وطباعة روشتة",
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: Color(0xFF0F172A),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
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
                  prefixIcon:
                      Icon(Icons.person_outline, color: AppColors.greyColor),
                  labelStyle: TextStyle(color: AppColors.greyColor),
                ),
                AppSpacing.hMD,
                CustomTextField(
                  controller: diagnosisController,
                  labelText: "التشخيص (Diagnosis)",
                  hintText: "أدخل التشخيص...",
                  maxLines: 3,
                  prefixIcon: Icon(Icons.description_outlined,
                      color: AppColors.greyColor),
                  labelStyle: TextStyle(color: AppColors.greyColor),
                ),
                AppSpacing.hMD,
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text("الأدوية (Medications)",
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: AppSizes.md)),
                    ),
                    Flexible(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.greenColor,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: addMedicine,
                        icon: Icon(Icons.add,
                            color: Colors.white, size: AppSizes.iconSM),
                        label: const Text("إضافة دواء",
                            style: TextStyle(color: Colors.white, fontSize: 12)),
                      ),
                    ),
                  ],
                ),
                AppSpacing.hSM,
                ...medicines.asMap().entries.map((entry) {
                  final index = entry.key;
                  final med = entry.value;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE8EEF5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("دواء ${index + 1}",
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey)),
                            if (medicines.length > 1)
                              InkWell(
                                onTap: () => removeMedicine(index),
                                child: Icon(Icons.delete_outline,
                                    color: Colors.red, size: AppSizes.iconMD),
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
                            title: Text(drug['name_en'],
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            subtitle: Text(
                              "${drug['scientific_name']} | ${drug['manufacturer']}",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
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
                                labelStyle:
                                    TextStyle(color: AppColors.greyColor),
                              ),
                            ),
                            AppSpacing.wSM,
                            Expanded(
                              child: CustomTextField(
                                controller: med['timing'],
                                hintText: "3 مرات",
                                labelText: "عدد المرات",
                                labelStyle:
                                    TextStyle(color: AppColors.greyColor),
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
                _sectionTitle(
                    "Required Tests / تحاليل مطلوبة",
                    Icons.biotech_outlined,
                    AppColors.blueColor, () {
                  setState(() => _testControllers.add(TextEditingController()));
                }),
                AppSpacing.hSM,
                ...List.generate(
                  _testControllers.length,
                  (index) => _dynamicSearchField(
                    _testControllers[index],
                    "اسم التحليل (مثال: CBC)",
                    Icons.biotech_outlined,
                    DrugDatabaseHelper.searchLabs,
                    () {
                      setState(() => _testControllers.removeAt(index));
                    },
                  ),
                ),
                if (_testControllers.isEmpty)
                  _emptyPlaceholder("لا يوجد تحاليل مطلوبة"),
                AppSpacing.hLG,

                // Required Scans
                _sectionTitle(
                    "Required Scans / أشعة مطلوبة",
                    Icons.image_search_outlined,
                    AppColors.blueColor, () {
                  setState(() => _scanControllers.add(TextEditingController()));
                }),
                AppSpacing.hSM,
                ...List.generate(
                  _scanControllers.length,
                  (index) => _dynamicSearchField(
                    _scanControllers[index],
                    "اسم الأشعة (مثال: أشعة مقطعية على العظام)",
                    Icons.image_search_outlined,
                    DrugDatabaseHelper.searchRadiology,
                    () {
                      setState(() => _scanControllers.removeAt(index));
                    },
                  ),
                ),
                if (_scanControllers.isEmpty)
                  _emptyPlaceholder("لا يوجد أشعة مطلوبة"),
                AppSpacing.hLG,

                // Wound Care
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE8EEF5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.healing_outlined,
                                  color: AppColors.greenColor,
                                  size: AppSizes.iconSM),
                              AppSpacing.wSM,
                              const Text("Wound Care / العناية بالجرح",
                                  style: TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                          Switch(
                            value: _hasWoundCare,
                            activeThumbColor: AppColors.greenColor,
                            onChanged: (v) => setState(() => _hasWoundCare = v),
                          ),
                        ],
                      ),
                      if (_hasWoundCare) ...[
                        AppSpacing.hMD,
                        const Text("تغيير الضمادة كل:",
                            style: TextStyle(fontSize: 13, color: Colors.grey)),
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
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE8EEF5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("موعد المراجعة",
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16)),
                          Switch(
                            value: _hasFollowUp,
                            activeThumbColor: AppColors.blueColor,
                            onChanged: (v) => setState(() => _hasFollowUp = v),
                          ),
                        ],
                      ),
                      if (_hasFollowUp) ...[
                        AppSpacing.hMD,
                        const Text("راجعني بعد:",
                            style: TextStyle(fontSize: 13, color: Colors.grey)),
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
                            border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(AppSizes.radiusMD)),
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
                        const SnackBar(
                            content: Text("من فضلك ادخل اسم المريض"),
                            backgroundColor: Colors.red),
                      );
                      return;
                    }
                    if (diagnosisController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text("من فضلك ادخل التشخيص"),
                            backgroundColor: Colors.red),
                      );
                      return;
                    }

                    final medicinesList = medicines
                        .map((m) => {
                              'name': m['name']!.text,
                              'dose': m['dose']!.text,
                              'timing': m['timing']!.text,
                              'duration': m['duration']!.text,
                              'instructions': m['instructions']!.text,
                            })
                        .toList();

                    final tests = _testControllers
                        .map((c) => c.text)
                        .where((t) => t.isNotEmpty)
                        .toList();
                    final scans = _scanControllers
                        .map((c) => c.text)
                        .where((s) => s.isNotEmpty)
                        .toList();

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
                      woundCareInstructions:
                          _woundCareInstructionsController.text,
                      hasFollowUp: _hasFollowUp,
                      followUpDays: _followUpDays,
                      followUpNotes: _followUpController.text,
                    );

                    Navigator.pop(context);
                    PrescriptionPrintHelper.printPrescription(
                        context, tempRecord);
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
