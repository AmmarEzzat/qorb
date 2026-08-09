import 'package:flutter/material.dart';
import '../features/medication/medication_adherence_service.dart';
import '../utils/Colors.dart';
import '../utils/medicine_adherence.dart';

class MedicineCard extends StatefulWidget {
  final String name;
  final String dose;
  final String time;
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
    final remainingDays = widget.durationDays - _courseDay;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(remainingDays > 0 ? "🌙" : "🎉",
                style: TextStyle(fontSize: 50)),
            SizedBox(height: 16),
            Text(
              remainingDays > 0
                  ? "أكملت جرعاتك اليوم ✅"
                  : "خلّصت مدة العلاج بالكامل ✅",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8),
            if (remainingDays > 0)
              Text(
                "باقي $remainingDays يوم من مدة العلاج\n"
                "نسبة التزامك: $_adherence%",
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                  height: 1.7,
                ),
                textAlign: TextAlign.center,
              )
            else
              Text(
                "نسبة التزامك النهائية: $_adherence%\n"
                "اللهم اشفِه شفاءً لا يُغادر سقماً 🤲",
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                  height: 1.7,
                ),
                textAlign: TextAlign.center,
              ),
          ],
        ),
        actions: [
          Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.greenColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => Navigator.pop(context),
              child: Text("آمين 🤍",
                  style: TextStyle(color: Colors.white)),
            ),
          ),
          SizedBox(height: 8),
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
          borderRadius: BorderRadius.circular(12),
        ),
        content: Row(
          children: [
            Icon(Icons.check_circle_outline,
                color: Colors.white, size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("تم ✅",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      )),
                  Text(
                    "باقي $remaining جرعة النهاردة • التزام $_adherence%",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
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
        margin: EdgeInsets.only(bottom: 10),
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
      margin: EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _takenToday ? Colors.green.shade50 : Colors.white,
        borderRadius: BorderRadius.circular(14),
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
                      ? Colors.green.withOpacity(0.15)
                      : Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _takenToday
                      ? Icons.check_circle_outline
                      : Icons.medication_outlined,
                  color: _takenToday ? Colors.green : Colors.orange,
                  size: 24,
                ),
              ),
              SizedBox(width: 12),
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
                              fontSize: 14,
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
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.purple.shade50,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              "لـ ${widget.ownerName}",
                              style: TextStyle(
                                color: Colors.purple,
                                fontSize: 10,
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
                                color: Colors.grey, fontSize: 12),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(" • ",
                            style: TextStyle(color: Colors.grey)),
                        Icon(Icons.access_time,
                            size: 12, color: Colors.grey),
                        SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            widget.time,
                            style: TextStyle(
                                color: Colors.grey, fontSize: 12),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8),
              Column(
                children: [
                  if (!_takenToday && !_courseFinished)
                    GestureDetector(
                      onTap: _markTaken,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.greenColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          "أخذت",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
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
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  else
                    Text(
                      "انتهت",
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  SizedBox(height: 6),
                  GestureDetector(
                    onTap: widget.hasReminder
                        ? widget.onCancelReminder
                        : widget.onSetReminder,
                    child: widget.hasReminder
                        ? Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              "إلغاء ⏰",
                              style: TextStyle(
                                color: Colors.red,
                                fontSize: 10,
                              ),
                            ),
                          )
                        : Icon(
                            Icons.notifications_outlined,
                            size: 18,
                            color: Colors.grey,
                          ),
                  ),
                ],
              ),
            ],
          ),

          SizedBox(height: 10),

          // Daily dose progress
          Row(
            children: List.generate(
              widget.totalTimesPerDay,
              (i) => Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsets.only(
                      right: i < widget.totalTimesPerDay - 1 ? 4 : 0),
                  decoration: BoxDecoration(
                    color: i < _takenTodayCount
                        ? Colors.green
                        : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),

          SizedBox(height: 8),

          // Course + adherence
          Row(
            children: [
              Icon(Icons.calendar_today_outlined,
                  size: 12, color: Colors.grey),
              SizedBox(width: 4),
              Text(
                "اليوم $_courseDay من ${widget.durationDays}",
                style: TextStyle(color: Colors.grey, fontSize: 11),
              ),
              Spacer(),
              Container(
                padding:
                    EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _adherenceColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "التزام $_adherence%",
                  style: TextStyle(
                    color: _adherenceColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 4),
          Text(
            "$_totalTaken / $_expectedSoFar جرعة",
            style: TextStyle(color: Colors.grey.shade500, fontSize: 10),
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
