// lib/Screens/HomeScreens/Doctor_Home/doctor_card.dart

// [ORG-DISABLED] مش محتاجين cloud_firestore هنا طول ما شارة المؤسسة متقفلة
// import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_details_screen.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/clinics/model/doctor_clinic_model.dart';
import 'package:shafy/features/clinics/view_model/clinics_cubit.dart'
    show fetchDoctorClinics;
import 'package:shafy/features/view_model/user_model.dart';
import 'package:shafy/utils/Colors.dart';

/// نقطة التبديل الوحيدة للسعر في شاشة البحث والكارت.
/// دلوقتي بتقرا consultationPrice القديم، ولما العيادات تتفعّل
/// هنخليها ترجّع minFee (أقل سعر بين عيادات الدكتور) من هنا بس.
extension DoctorFeeX on UserModel {
  double? get displayFee {
    final p = consultationPrice;
    return (p != null && p > 0) ? p : null;
  }
}

class DoctorCard extends StatelessWidget {
  final int index;
  final UserModel doctor;
  final bool selectMode;
  final Function(UserModel)? onSelect;

  const DoctorCard({
    super.key,
    required this.doctor,
    required this.index,
    this.selectMode = false,
    this.onSelect,
  });

  /// كاش قصير لمواقع العيادات من doctorClinics (مصدر الحقيقة).
  static final Map<String, _LocCacheEntry> _locCache = {};
  static const Duration _locTtl = Duration(seconds: 30);

  static void invalidateLocationCache([String? doctorId]) {
    if (doctorId == null) {
      _locCache.clear();
    } else {
      _locCache.remove(doctorId);
    }
  }

  // [ORG-DISABLED] كاش استعلامات المؤسسات (كان بيتقري مع كل كارت)
  // static final Map<String, Future<QuerySnapshot>> _assignmentFutures = {};
  //
  // Future<QuerySnapshot> _getAssignmentFuture(String doctorUid) {
  //   return _assignmentFutures.putIfAbsent(
  //     doctorUid,
  //         () => FirebaseFirestore.instance
  //         .collection('doctorClinicAssignments')
  //         .where('doctorId', isEqualTo: doctorUid)
  //         .where('status', isEqualTo: 'accepted')
  //         .limit(2)
  //         .get(),
  //   );
  // }

  Future<void> _openDetails(BuildContext context) async {
    await Navigator.pushNamed(
      context,
      DoctorDetailsScreen.route,
      arguments: doctor,
    );
    if (context.mounted) {
      context.read<AppointmentCubit>().getPatientAppointments();
    }
  }

  @override
  Widget build(BuildContext context) {
    final fee = doctor.displayFee;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE8EEF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: selectMode ? null : () => _openDetails(context),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildAvatar(),
                    const SizedBox(width: 12),
                    Expanded(child: _buildInfo()),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(height: 1, color: Colors.grey.shade200),
                const SizedBox(height: 12),
                _buildFooter(context, fee),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ───────────────────────── Avatar ─────────────────────────
  Widget _buildAvatar() {
    return SizedBox(
      width: 76,
      height: 76,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: AppColors.blueColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.blueColor.withValues(alpha: 0.14),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(17),
              child: doctor.photoUrl != null && doctor.photoUrl!.isNotEmpty
                  ? Image.network(
                      doctor.photoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _avatarFallback(),
                    )
                  : _avatarFallback(),
            ),
          ),
          if (doctor.isVerified == true)
            PositionedDirectional(
              bottom: -4,
              end: -4,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: const Icon(Icons.verified,
                    color: Color(0xFF1E9E5A), size: 18),
              ),
            ),
        ],
      ),
    );
  }

  Widget _avatarFallback() => Center(
    child: Icon(Icons.medical_services_outlined,
        color: AppColors.blueColor, size: 34),
  );

  // ───────────────────────── Info ─────────────────────────
  /// Fallback من users لو مفيش عيادات / لسه التحميل.
  String get _fallbackLocation {
    if (doctor.clinicLocations.isNotEmpty) {
      return doctor.clinicLocations.join(' · ');
    }
    return [doctor.area, doctor.governorate]
        .whereType<String>()
        .where((s) => s.trim().isNotEmpty)
        .join('، ');
  }

  String _locationsFromClinics(List<DoctorClinicModel> clinics) {
    final locations = <String>[];
    for (final c in clinics) {
      final short = c.shortLocation;
      if (short.isNotEmpty) {
        locations.add(short);
      } else if (c.address.trim().isNotEmpty) {
        locations.add(c.address.trim());
      }
    }
    return locations.join(' · ');
  }

  Future<String> _loadLocationText() async {
    final uid = doctor.uid;
    final hit = _locCache[uid];
    if (hit != null && DateTime.now().difference(hit.at) < _locTtl) {
      return hit.text.isNotEmpty ? hit.text : _fallbackLocation;
    }
    try {
      final clinics = await fetchDoctorClinics(uid, onlyActive: true);
      final text = _locationsFromClinics(clinics);
      _locCache[uid] = _LocCacheEntry(text, DateTime.now());
      return text.isNotEmpty ? text : _fallbackLocation;
    } catch (_) {
      return _fallbackLocation;
    }
  }

  Widget _buildInfo() {

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'د. ${doctor.name ?? ''}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 16.5,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Flexible(
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.blueColor.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  doctor.specialization ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.blueColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            // [ORG-DISABLED] شارة فرع/عيادة المؤسسة (الكود الأصلي في
            // branch feature/organizations، لإرجاعه شيل التعليق وارجع
            // كاش _assignmentFutures والـ import فوق)
            //
            // if (doctor.organizationId != null) ...[
            //   const SizedBox(width: 6),
            //   FutureBuilder<QuerySnapshot>(
            //     future: _getAssignmentFuture(doctor.uid),
            //     builder: (context, snap) {
            //       final docs = snap.data?.docs ?? [];
            //       if (docs.isEmpty) return const SizedBox();
            //
            //       final first = docs.first.data() as Map<String, dynamic>;
            //       final label = docs.length > 1
            //           ? "${first['branchName'] ?? ''} +${docs.length - 1}"
            //           : "${first['branchName'] ?? ''} — ${first['clinicName'] ?? ''}";
            //
            //       return Flexible(
            //         child: Container(
            //           padding: const EdgeInsets.symmetric(
            //               horizontal: 6, vertical: 3),
            //           decoration: BoxDecoration(
            //             color: Colors.indigo.withValues(alpha: 0.08),
            //             borderRadius: BorderRadius.circular(8),
            //           ),
            //           child: Row(
            //             mainAxisSize: MainAxisSize.min,
            //             children: [
            //               const Icon(Icons.local_hospital_outlined,
            //                   size: 10, color: Colors.indigo),
            //               const SizedBox(width: 3),
            //               Flexible(
            //                 child: Text(
            //                   label,
            //                   overflow: TextOverflow.ellipsis,
            //                   style: const TextStyle(
            //                     color: Colors.indigo,
            //                     fontSize: 10,
            //                     fontWeight: FontWeight.w600,
            //                   ),
            //                 ),
            //               ),
            //             ],
            //           ),
            //         ),
            //       );
            //     },
            //   ),
            // ],
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ratingPill(),
            Expanded(child: _buildLocationLabel()),
          ],
        ),
        if (doctor.summary?.isNotEmpty == true) ...[
          const SizedBox(height: 8),
          Text(
            doctor.summary!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 12,
              height: 1.45,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildLocationLabel() {
    return FutureBuilder<String>(
      future: _loadLocationText(),
      builder: (context, snap) {
        final text = (snap.data ?? _fallbackLocation).trim();
        if (text.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsetsDirectional.only(start: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.location_on_outlined,
                  size: 14, color: Colors.grey.shade500),
              const SizedBox(width: 2),
              Expanded(
                child: Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style:
                      TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _ratingPill() {
    if (doctor.ratingCount == 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          'بدون تقييم',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 11.5),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4D6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF5A623)),
          const SizedBox(width: 3),
          Text(
            doctor.rating.toStringAsFixed(1),
            style: const TextStyle(
                fontWeight: FontWeight.w800, fontSize: 12.5),
          ),
          const SizedBox(width: 3),
          Text(
            '(${doctor.ratingCount})',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
          ),
        ],
      ),
    );
  }

  // ───────────────────────── Footer ─────────────────────────
  Widget _buildFooter(BuildContext context, double? fee) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('سعر الكشف',
                  style:
                  TextStyle(color: Colors.grey.shade500, fontSize: 11.5)),
              const SizedBox(height: 2),
              Text(
                fee != null ? '${fee.toStringAsFixed(0)} جنيه' : 'غير محدد',
                style: TextStyle(
                  color: fee != null ? AppColors.greenColor : Colors.grey,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ),
        if (!selectMode)
          ElevatedButton.icon(
            onPressed: () => _openDetails(context),
            icon: const Icon(Icons.calendar_month_rounded,
                size: 18, color: Colors.white),
            label: const Text(
              'احجز موعد',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
            style: ElevatedButton.styleFrom(
              minimumSize: Size.zero,
              backgroundColor: AppColors.greenColor,
              elevation: 0,
              padding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          )
        else
          ElevatedButton(
            onPressed: () => onSelect?.call(doctor),
            style: ElevatedButton.styleFrom(
              minimumSize: Size.zero,
              backgroundColor: AppColors.blueColor,
              elevation: 0,
              padding:
              const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('اختيار',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
      ],
    );
  }
}

class _LocCacheEntry {
  final String text;
  final DateTime at;
  _LocCacheEntry(this.text, this.at);
}