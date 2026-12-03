import 'package:flutter/material.dart';
import 'package:shafy/utils/app_Styles.dart';
import '../features/medication/medication_adherence_service.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import '../utils/Colors.dart';
import '../utils/medicine_adherence.dart';

class MedicineCard extends StatefulWidget {
  final String name;
  final String dose;
  final String time;
  final String? instructions;
  final int totalTimesPerDay;
  final int durationDays;
  final DateTime startDate;
  final String recordId;
  final int medicineIndex;
  final String patientId;
  final String? ownerName;
  final String? familyMemberId;
  final VoidCallback? onSetReminder;
  final VoidCallback? onCancelReminder;
  final bool hasReminder;
  final VoidCallback? onMarkTaken;

  const MedicineCard({
    super.key,
    required this.name,
    required this.dose,
    required this.time,
    this.instructions,
    required this.recordId,
    required this.medicineIndex,
    required this.patientId,
    required this.startDate,
    required this.onSetReminder,
    this.totalTimesPerDay = 1,
    this.durationDays = 7,
    this.ownerName,
    this.familyMemberId,
    this.onCancelReminder,
    this.hasReminder = false,
    this.onMarkTaken,
  });

  @override
  State<MedicineCard> createState() => _MedicineCardState();
}

class _MedicineCardState extends State<MedicineCard> {
  bool _loading = true;
  bool _takenToday = false;
  int _takenTodayCount = 0;
  int _totalTaken = 0;

  int get _courseDay =>
      courseDayNumber(widget.startDate).clamp(1, widget.durationDays);

  int get _expectedSoFar => expectedDosesSoFar(
        startDate: widget.startDate,
        durationDays: widget.durationDays,
        timesPerDay: widget.totalTimesPerDay,
      );

  int get _adherence => adherencePercent(
        totalTaken: _totalTaken,
        expected: _expectedSoFar,
      );

  bool get _courseFinished =>
      !isMedicineActive(widget.startDate, widget.durationDays);

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    final todayKey = DateTime.now().toString().substring(0, 10);
    final data = await MedicationAdherenceService.instance.getLog(
      patientId: widget.patientId,
      recordId: widget.recordId,
      medicineIndex: widget.medicineIndex,
    );

    if (!mounted) return;
    final daily = Map<String, dynamic>.from(data?['dailyTaken'] as Map? ?? {});
    final todayCount = (daily[todayKey] as num?)?.toInt() ?? 0;
    final total = (data?['totalTaken'] as num?)?.toInt() ?? 0;

    setState(() {
      _takenTodayCount = todayCount;
      _takenToday = todayCount >= widget.totalTimesPerDay;
      _totalTaken = total;
      _loading = false;
    });
  }

  Future<void> _markTaken() async {
    if (_takenToday || _courseFinished) return;

    final result = await MedicationAdherenceService.instance.markDoseTaken(
      patientId: widget.patientId,
      recordId: widget.recordId,
      medicineIndex: widget.medicineIndex,
      medicineName: widget.name,
      dose: widget.dose,
      timesPerDay: widget.totalTimesPerDay,
      durationDays: widget.durationDays,
      startDate: widget.startDate,
      ownerName: widget.ownerName,
      familyMemberId: widget.familyMemberId,
    );

    if (!mounted) return;
    setState(() {
      _takenTodayCount = result.takenToday;
      _takenToday = result.takenToday >= widget.totalTimesPerDay;
      _totalTaken = result.totalTaken;
    });

    widget.onMarkTaken?.call();

    if (_takenToday) {
      _showDayCompleteMessage();
    } else {
      _showNextDoseMessage(
          widget.totalTimesPerDay - result.takenToday);
    }
  }

  void _showDayCompleteMessage() {
    if (!mounted) return;
    final remainingDays = widget.durationDays - _courseDay;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusXL),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(remainingDays > 0 ? "🌙" : "🎉",
                style: const TextStyle(fontSize: 50)),
            AppSpacing.hLG,
            Text(
              remainingDays > 0
                  ? "أكملت جرعاتك اليوم ✅"
                  : "خلّصت مدة العلاج بالكامل ✅",
              style: AppStyles.h3,
              textAlign: TextAlign.center,
            ),
            AppSpacing.hSM,
            Text(
              "اللهم اشفِه شفاءً لا يُغادر سقماً،\nولا يُبقي ألماً 🤲",
              style: AppStyles.bodyMD.copyWith(
                  color: Colors.grey, height: 1.8),
              textAlign: TextAlign.center,
            ),
            if (remainingDays > 0) ...[
              AppSpacing.hMD,
              Text(
                "باقي $remainingDays يوم من مدة العلاج",
                style: AppStyles.bodySM,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
        actions: [
          Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.greenColor,
                minimumSize: Size(AppSizes.w(40), AppSizes.btnSM),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                ),
              ),
              onPressed: () => Navigator.pop(context),
              child: Text("آمين 🤍",
                  style: AppStyles.labelMDWhite),
            ),
          ),
          AppSpacing.hSM,
        ],
      ),
    );
  }

  void _showNextDoseMessage(int remaining) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.greenColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusMD),
        ),
        content: Row(
          children: [
            Icon(Icons.check_circle_outline,
                color: Colors.white, size: AppSizes.iconMD),
            AppSpacing.wSM,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("تم ✅",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: AppSizes.md,
                      )),
                  Text(
                    "باقي $remaining جرعة النهاردة • التزام $_adherence%",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: AppSizes.sm,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        duration: Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Container(
        margin: EdgeInsets.only(bottom: AppSizes.spaceMD),
        height: 80,
        alignment: Alignment.center,
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return Container(
      margin: EdgeInsets.only(bottom: AppSizes.spaceMD),
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _takenToday ? Colors.green.shade50 : Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
        border: Border.all(
          color: _takenToday
              ? Colors.green.shade200
              : (widget.ownerName != null
                  ? Colors.purple.shade100
                  : Colors.grey.shade200),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _takenToday
                      ? Colors.green.withValues(alpha: 0.15)
                      : Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                ),
                child: Icon(
                  _takenToday
                      ? Icons.check_circle_outline
                      : Icons.medication_outlined,
                  color: _takenToday ? Colors.green : Colors.orange,
                  size: AppSizes.iconLG,
                ),
              ),
              AppSpacing.wMD,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.name,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: AppSizes.md,
                              decoration: _takenToday
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: _takenToday
                                  ? Colors.grey
                                  : Colors.black,
                            ),
                          ),
                        ),
                        if (widget.ownerName != null)
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: AppSizes.spaceXS, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.purple.shade50,
                              borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                            ),
                            child: Text(
                              "لـ ${widget.ownerName}",
                              style: TextStyle(
                                color: Colors.purple,
                                fontSize: AppSizes.xs,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: 3),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            widget.dose,
                            style: TextStyle(
                                color: Colors.grey, fontSize: AppSizes.sm),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(" • ",
                            style: TextStyle(color: Colors.grey)),
                        Icon(Icons.access_time,
                            size: AppSizes.xs, color: Colors.grey),
                        SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            widget.time,
                            style: TextStyle(
                                color: Colors.grey, fontSize: AppSizes.sm),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (widget.instructions != null && widget.instructions!.isNotEmpty) ...[
                      SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(Icons.info_outline, size: 12, color: Colors.orange.shade800),
                          SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              "تعليمات: ${widget.instructions}",
                              style: TextStyle(color: Colors.orange.shade800, fontSize: AppSizes.xs),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              AppSpacing.wSM,
              Column(
                children: [
                  if (!_takenToday && !_courseFinished)
                    GestureDetector(
                      onTap: _markTaken,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceXS),
                        decoration: BoxDecoration(
                          color: AppColors.greenColor,
                          borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                        ),
                        child: Text(
                          "أخذت",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: AppSizes.xs,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    )
                  else if (_takenToday)
                    Text(
                      "✅ اليوم",
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: AppSizes.xs,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  else
                    Text(
                      "انتهت",
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: AppSizes.xs,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  AppSpacing.hXS,
                  GestureDetector(
                    onTap: widget.hasReminder
                        ? widget.onCancelReminder
                        : widget.onSetReminder,
                    child: widget.hasReminder
                        ? Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: AppSizes.spaceXS, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                            ),
                            child: Text(
                              "إلغاء ⏰",
                              style: TextStyle(
                                color: Colors.red,
                                fontSize: AppSizes.xs,
                              ),
                            ),
                          )
                        : Icon(
                            Icons.notifications_outlined,
                            size: AppSizes.iconSM,
                            color: Colors.grey,
                          ),
                  ),
                ],
              ),
            ],
          ),

          AppSpacing.hMD,

          // Daily dose progress
          Row(
            children: List.generate(
              widget.totalTimesPerDay,
              (i) => Expanded(
                child: Container(
                  height: AppSizes.spaceXS,
                  margin: EdgeInsets.only(
                      right: i < widget.totalTimesPerDay - 1 ? 4 : 0),
                  decoration: BoxDecoration(
                    color: i < _takenTodayCount
                        ? Colors.green
                        : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                  ),
                ),
              ),
            ),
          ),

          AppSpacing.hSM,

          // Course + adherence
          Row(
            children: [
              Icon(Icons.calendar_today_outlined,
                  size: AppSizes.xs, color: Colors.grey),
              AppSpacing.wXS,
              Text(
                "اليوم $_courseDay من ${widget.durationDays}",
                style: TextStyle(color: Colors.grey, fontSize: AppSizes.xs),
              ),
              Container(
                padding:
                    EdgeInsets.symmetric(horizontal: AppSizes.spaceSM, vertical: 3),
                decoration: BoxDecoration(
                  color: _adherenceColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                ),
                child: Text(
                  "التزام $_adherence%",
                  style: TextStyle(
                    color: _adherenceColor,
                    fontSize: AppSizes.xs,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          AppSpacing.hXS,
          Text(
            "$_totalTaken / $_expectedSoFar جرعة",
            style: TextStyle(color: Colors.grey.shade500, fontSize: AppSizes.xs),
          ),
        ],
      ),
    );
  }

  Color get _adherenceColor {
    if (_adherence >= 80) return Colors.green;
    if (_adherence >= 50) return Colors.orange;
    return Colors.red;
  }
}
