import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'package:shafy/features/assistant/model/assistnt_model.dart';
import 'package:shafy/features/clinics/model/doctor_clinic_model.dart';
import 'package:shafy/utils/Colors.dart';

/// هل الحجز جاي من التطبيق (وليس إضافة يدوية / walk-in)؟
bool isAppBooking(AppointmentModel apt) {
  final pid = apt.patientId.trim();
  return !pid.startsWith('walk-in') && apt.time.trim() != 'حجز يدوي';
}

/// هل الكشف تم/مكتمل فعلياً (لتُحتسب قيمته في الأرباح)؟
bool isCompletedAppointment(AppointmentModel apt) {
  return apt.status == 'completed' || apt.status == 'done';
}

/// هل المريض مسجّل على التطبيق ويمكن كتابة روشتة إلكترونية له مباشرة؟
bool isRegisteredAppPatient(AppointmentModel? apt) {
  if (apt == null) return false;
  final pid = apt.patientId.trim();
  return pid.isNotEmpty && !pid.startsWith('walk-in') && pid.length >= 20;
}

/// يرجّع سعر الكشف الفعلي للموعد (من الحجز → ثم من العيادة → ثم من بروفايل الدكتور).
double resolveAppointmentFee(
  AppointmentModel apt, {
  List<DoctorClinicModel> clinics = const [],
  double doctorPrice = 0.0,
}) {
  if (apt.consultationFee > 0) return apt.consultationFee;
  if (apt.clinicId != null && apt.clinicId!.isNotEmpty) {
    for (final c in clinics) {
      if (c.id == apt.clinicId && c.consultationFee > 0) {
        return c.consultationFee;
      }
    }
  }
  return doctorPrice > 0 ? doctorPrice : 0.0;
}

String formatMoneyEgp(double amount) {
  return NumberFormat('#,##0', 'en_US').format(amount.round());
}

/// شيبس اختيار العيادة داخل الهيدر الأزرق (تظهر فقط لو الدكتور عنده أكتر من عيادة).
class DoctorClinicFilterChips extends StatelessWidget {
  final List<DoctorClinicModel> clinics;
  final String? selectedClinicId;
  final ValueChanged<String?> onChanged;

  const DoctorClinicFilterChips({
    super.key,
    required this.clinics,
    required this.selectedClinicId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (clinics.length <= 1) return const SizedBox.shrink();

    Widget chip(String label, String? id) {
      final selected = selectedClinicId == id;
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: Material(
          color: selected ? Colors.white : Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: () => onChanged(id),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.28),
                ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? const Color(0xFF143F73) : Colors.white,
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          chip('كل العيادات', null),
          for (final c in clinics) chip(c.name, c.id),
        ],
      ),
    );
  }
}

/// كارت إحصائي طافي على حافة الهيدر (حجز اليوم / جنيه الأرباح المكتملة).
class DoctorScheduleStatCard extends StatelessWidget {
  final String value;
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const DoctorScheduleStatCard({
    super.key,
    required this.value,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE8EEF5)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, color: color, size: 16),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: color,
                        height: 1.1,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// معاينة حية لقائمة انتظار اليوم (أقصى 3 مرضى) بنفس تصميم اللاندينج.
class DoctorTodayQueuePreview extends StatelessWidget {
  final List<QueueModel> queueItems;
  final Map<String, AppointmentModel> appointmentsById;
  final bool showClinicBadge;
  final String? selectedClinicName;
  final VoidCallback onViewAll;
  final ValueChanged<QueueModel> onItemTap;

  const DoctorTodayQueuePreview({
    super.key,
    required this.queueItems,
    required this.appointmentsById,
    required this.showClinicBadge,
    this.selectedClinicName,
    required this.onViewAll,
    required this.onItemTap,
  });

  @override
  Widget build(BuildContext context) {
    final active = queueItems
        .where((q) => q.status == 'in_consultation' || q.status == 'waiting')
        .toList()
      ..sort((a, b) {
        final aNow = a.status == 'in_consultation' ? 0 : 1;
        final bNow = b.status == 'in_consultation' ? 0 : 1;
        if (aNow != bNow) return aNow.compareTo(bNow);
        return a.orderNumber.compareTo(b.orderNumber);
      });

    final visible = active.take(3).toList();
    final firstWaitingIndex = visible.indexWhere((q) => q.status == 'waiting');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header row
          Row(
            children: [
              const Text(
                'قائمة الانتظار اليوم',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              if (active.isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.greenColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${active.length}',
                    style: const TextStyle(
                      color: Color(0xFF0E8466),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              TextButton(
                onPressed: onViewAll,
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'عرض الكل',
                      style: TextStyle(
                        color: AppColors.blueColor,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 12,
                      color: AppColors.blueColor,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (visible.isEmpty)
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                onTap: onViewAll,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE8EEF5)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.blueColor.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.event_available_rounded,
                          color: AppColors.blueColor,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedClinicName == null
                                  ? 'لا يوجد مرضى في الانتظار الآن'
                                  : 'لا يوجد انتظار في $selectedClinicName',
                              style: const TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'اضغط لفتح قائمة اليوم أو إضافة كشف مباشر',
                              style: TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: Color(0xFF94A3B8),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            for (int i = 0; i < visible.length; i++) ...[
              _QueuePreviewTile(
                item: visible[i],
                appointment: visible[i].appointmentId != null
                    ? appointmentsById[visible[i].appointmentId]
                    : null,
                isCurrent: visible[i].status == 'in_consultation',
                isNext: i == firstWaitingIndex,
                showClinicBadge: showClinicBadge,
                onTap: () => onItemTap(visible[i]),
              ),
              if (i < visible.length - 1) const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _QueuePreviewTile extends StatelessWidget {
  final QueueModel item;
  final AppointmentModel? appointment;
  final bool isCurrent;
  final bool isNext;
  final bool showClinicBadge;
  final VoidCallback onTap;

  const _QueuePreviewTile({
    required this.item,
    required this.appointment,
    required this.isCurrent,
    required this.isNext,
    required this.showClinicBadge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = item.patientName.trim().isNotEmpty
        ? item.patientName.trim()
        : (item.isManual ? 'كشف مباشر' : 'مريض');

    final aptTime = (appointment?.time ?? '').trim();
    final hasRealTime = aptTime.isNotEmpty && aptTime != 'حجز يدوي';

    final String subtitle;
    if (isCurrent) {
      subtitle = 'جاري الكشف';
    } else if (isNext && hasRealTime) {
      subtitle = 'التالي · $aptTime';
    } else if (isNext) {
      subtitle = 'التالي في الدور';
    } else if (hasRealTime) {
      subtitle = 'في الانتظار · $aptTime';
    } else {
      subtitle = 'في الانتظار';
    }

    final clinicLabel = (item.clinicName ?? appointment?.clinicName ?? '').trim();

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isCurrent
                  ? AppColors.greenColor
                  : const Color(0xFFE8EEF5),
              width: isCurrent ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: isCurrent
                    ? AppColors.greenColor.withValues(alpha: 0.10)
                    : const Color(0xFF0F172A).withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: isCurrent
                      ? AppColors.greenColor
                      : const Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '${item.orderNumber > 0 ? item.orderNumber : '•'}',
                  style: TextStyle(
                    color: isCurrent ? Colors.white : const Color(0xFF475569),
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                              height: 1.25,
                            ),
                          ),
                        ),
                        if (item.isManual) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'كشف مباشر',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.amber.shade900,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isCurrent
                            ? const Color(0xFF0E8466)
                            : const Color(0xFF64748B),
                        fontWeight:
                            isCurrent ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (showClinicBadge && clinicLabel.isNotEmpty) ...[
                const SizedBox(width: 6),
                Container(
                  constraints: const BoxConstraints(maxWidth: 105),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.blueColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    clinicLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.blueColor,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// كارت «بعد الكشف / اكتب الروشتة» الأخضر المتدرج.
class DoctorWritePrescriptionCta extends StatelessWidget {
  final String? currentPatientName;
  final bool isDirectPatient;
  final VoidCallback onTap;

  const DoctorWritePrescriptionCta({
    super.key,
    this.currentPatientName,
    this.isDirectPatient = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final name = (currentPatientName ?? '').trim();
    final caption = name.isEmpty
        ? 'بعد الكشف'
        : (isDirectPatient
            ? 'بعد الكشف · $name'
            : 'بعد الكشف · $name (كشف مباشر)');
    final title = isDirectPatient || name.isEmpty
        ? 'اكتب الروشتة'
        : 'اختر مريض واكتب الروشتة';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  Color(0xFF14A37F),
                  Color(0xFF0E8466),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF14A37F).withValues(alpha: 0.28),
                  blurRadius: 16,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.24),
                    ),
                  ),
                  child: const Icon(
                    Icons.edit_note_rounded,
                    color: Colors.white,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
