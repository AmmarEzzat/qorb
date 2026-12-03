// lib/Screens/clinics/manage_clinics_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/clinics/model/doctor_clinic_model.dart';
import 'package:shafy/features/clinics/view_model/clinics_cubit.dart';
import 'package:shafy/utils/Colors.dart';

// ═════════════════════════ قائمة العيادات ═════════════════════════
class ManageClinicsScreen extends StatelessWidget {
  static const String route = "ManageClinicsScreen";
  const ManageClinicsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ClinicsCubit()..load(),
      child: const _ManageClinicsView(),
    );
  }
}

class _ManageClinicsView extends StatelessWidget {
  const _ManageClinicsView();

  Future<void> _openEditor(BuildContext context,
      [DoctorClinicModel? clinic]) async {
    final cubit = context.read<ClinicsCubit>();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: ClinicEditScreen(clinic: clinic),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: AppColors.blueColor,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        title: const Text('عياداتي',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.greenColor,
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('إضافة عيادة',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: BlocBuilder<ClinicsCubit, ClinicsState>(
        builder: (context, state) {
          if (state is ClinicsLoading || state is ClinicsInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is ClinicsError) {
            return Center(child: Text(state.message));
          }
          final clinics = (state as ClinicsLoaded).clinics;
          if (clinics.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.local_hospital_outlined,
                        size: 64, color: Colors.grey.shade300),
                    const SizedBox(height: 12),
                    const Text('لسه مضفتش أي عيادة',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 6),
                    Text(
                      'ضيف عيادتك بالسعر والمواعيد عشان المرضى يقدروا يحجزوا.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final err =
                        await context.read<ClinicsCubit>().migrateLegacy();
                        if (err != null && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(err),
                                backgroundColor: Colors.red),
                          );
                        }
                      },
                      icon: const Icon(Icons.auto_fix_high_outlined),
                      label: const Text('حوّل بياناتي القديمة لعيادة'),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: clinics.length,
            itemBuilder: (_, i) => _ClinicTile(
              clinic: clinics[i],
              onEdit: () => _openEditor(context, clinics[i]),
            ),
          );
        },
      ),
    );
  }
}

class _ClinicTile extends StatelessWidget {
  final DoctorClinicModel clinic;
  final VoidCallback onEdit;
  const _ClinicTile({required this.clinic, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final days = clinic.workingDays.map((d) => kDayNamesAr[d]).join(' · ');
    return Opacity(
      opacity: clinic.isActive ? 1 : 0.55,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(clinic.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 16)),
                ),
                if (!clinic.isActive)
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text('موقوفة', style: TextStyle(fontSize: 11)),
                  ),
                IconButton(
                  icon: Icon(Icons.edit_outlined, color: AppColors.blueColor),
                  onPressed: onEdit,
                ),
              ],
            ),
            if (clinic.shortLocation.isNotEmpty || clinic.address.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Icon(Icons.location_on_outlined,
                        size: 15, color: Colors.grey.shade500),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        [clinic.shortLocation, clinic.address]
                            .where((s) => s.isNotEmpty)
                            .join(' - '),
                        style: TextStyle(
                            color: Colors.grey.shade700, fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
            Text('$days',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5)),
            const SizedBox(height: 8),
            Text('${clinic.consultationFee.toStringAsFixed(0)} جنيه',
                style: TextStyle(
                    color: AppColors.greenColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 17)),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════ إضافة / تعديل عيادة ═════════════════════════
class ClinicEditScreen extends StatefulWidget {
  final DoctorClinicModel? clinic;
  const ClinicEditScreen({super.key, this.clinic});

  @override
  State<ClinicEditScreen> createState() => _ClinicEditScreenState();
}

class _ClinicEditScreenState extends State<ClinicEditScreen> {
  final _name = TextEditingController();
  final _governorate = TextEditingController();
  final _area = TextEditingController();
  final _address = TextEditingController();
  final _fee = TextEditingController();
  late Map<String, ClinicDaySchedule> _schedule;
  bool _isActive = true;
  bool _saving = false;

  static const _durations = [15, 20, 30, 45, 60];

  bool get _isEdit => widget.clinic != null;

  @override
  void initState() {
    super.initState();
    final c = widget.clinic;
    _schedule = DoctorClinicModel.emptySchedule();
    if (c != null) {
      _name.text = c.name;
      _governorate.text = c.governorate;
      _area.text = c.area;
      _address.text = c.address;
      _fee.text = c.consultationFee.toStringAsFixed(0);
      _isActive = c.isActive;
      for (final d in DoctorClinicModel.dayKeys) {
        _schedule[d] = c.dayOf(d);
      }
    } else {
      // أول عيادة: نملّي الاسم والمحافظة والمنطقة من بيانات التسجيل
      final st = context.read<ClinicsCubit>().state;
      if (st is ClinicsLoaded && st.clinics.isEmpty) {
        _prefillFromProfile();
      }
    }
  }

  Future<void> _prefillFromProfile() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      final u = (await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get())
          .data() ??
          {};
      if (!mounted) return;
      setState(() {
        if (_name.text.isEmpty) _name.text = (u['clinicName'] ?? '').toString();
        if (_governorate.text.isEmpty) {
          _governorate.text = (u['governorate'] ?? '').toString();
        }
        if (_area.text.isEmpty) _area.text = (u['area'] ?? '').toString();
        if (_address.text.isEmpty) {
          _address.text = (u['clinicAddress'] ?? '').toString();
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    for (final c in [_name, _governorate, _area, _address, _fee]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickTime(String day, bool isStart) async {
    final cur = _schedule[day]!;
    final parts = (isStart ? cur.startTime : cur.endTime).split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime:
      TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
    );
    if (picked == null) return;
    final value =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      _schedule[day] = isStart
          ? cur.copyWith(startTime: value)
          : cur.copyWith(endTime: value);
    });
  }

  Future<void> _save() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final base = widget.clinic;

    final clinic = DoctorClinicModel(
      id: base?.id ?? '',
      doctorId: uid,
      name: _name.text.trim(),
      governorate: _governorate.text.trim(),
      area: _area.text.trim(),
      address: _address.text.trim(),
      consultationFee: double.tryParse(_fee.text.trim()) ?? 0,
      country: base?.country ?? 'EG',
      currency: base?.currency ?? 'EGP',
      schedule: _schedule,
      isActive: _isActive,
      createdAt: base?.createdAt,
    );

    setState(() => _saving = true);
    final error = await context.read<ClinicsCubit>().save(clinic);
    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
      return;
    }
    Navigator.pop(context);
  }

  InputDecoration _dec(String label, {String? hint}) => InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: Colors.grey.shade300),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: Colors.grey.shade300),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: AppColors.blueColor,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        title: Text(_isEdit ? 'تعديل العيادة' : 'عيادة جديدة',
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: _name, decoration: _dec('اسم العيادة')),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                  child: TextField(
                      controller: _governorate,
                      decoration: _dec('المحافظة'))),
              const SizedBox(width: 12),
              Expanded(
                  child: TextField(
                      controller: _area, decoration: _dec('المنطقة'))),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _address,
            decoration: _dec('العنوان بالتفصيل', hint: 'شارع، علامة مميزة، دور'),
            maxLines: 2,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _fee,
            keyboardType: TextInputType.number,
            decoration: _dec('سعر الكشف (جنيه)'),
          ),
          const SizedBox(height: 20),
          const Text('مواعيد العيادة',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 8),
          for (final day in DoctorClinicModel.dayKeys) _dayCard(day),
          if (_isEdit)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('العيادة شغالة وتظهر للمرضى'),
              value: _isActive,
              activeColor: AppColors.greenColor,
              onChanged: (v) => setState(() => _isActive = v),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.greenColor,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: _saving
                  ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white))
                  : const Text('حفظ العيادة',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15)),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _dayCard(String day) {
    final d = _schedule[day]!;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border:
        d.isWorking ? Border.all(color: AppColors.blueColor) : null,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(kDayNamesAr[day]!,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15)),
              ),
              Switch(
                value: d.isWorking,
                activeColor: AppColors.blueColor,
                onChanged: (v) => setState(
                        () => _schedule[day] = d.copyWith(isWorking: v)),
              ),
            ],
          ),
          if (d.isWorking) ...[
            Row(
              children: [
                Expanded(child: _timeBox('من', d.startTime, () => _pickTime(day, true))),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text('←', style: TextStyle(color: Colors.grey)),
                ),
                Expanded(child: _timeBox('لحد', d.endTime, () => _pickTime(day, false))),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('مدة الكشف:',
                      style: TextStyle(
                          color: Colors.grey.shade600, fontSize: 12.5)),
                  for (final m in _durations)
                    ChoiceChip(
                      label: Text('$m د'),
                      selected: d.appointmentDuration == m,
                      selectedColor:
                      AppColors.blueColor.withValues(alpha: 0.18),
                      onSelected: (_) => setState(() =>
                      _schedule[day] = d.copyWith(appointmentDuration: m)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Widget _timeBox(String label, String value, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(label,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
            Text(value,
                style: TextStyle(
                    fontWeight: FontWeight.w800, color: AppColors.blueColor)),
          ],
        ),
      ),
    );
  }
}