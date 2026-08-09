import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shafy/features/medication/medication_adherence_service.dart';
import 'package:shafy/features/view_model/record_model.dart';
import '../../../../utils/Colors.dart';
import '../../../../utils/app_Styles.dart';
import '../../../../utils/medicine_adherence.dart';

class MedicalRecordDetailsScreen extends StatelessWidget {
  static const String route = "MedicalRecordDetailsScreen";
  const MedicalRecordDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final record = ModalRoute.of(context)?.settings.arguments;
    if (record == null || record is! RecordModel) {
      return Scaffold(body: Center(child: Text("No record found")));
    }
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: AppColors.blueColor,
          iconTheme: IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Column(
            children: [
              Text("Medical Record", style: AppStyles.semi20white),
              Text("السجل الطبي", style: AppStyles.w800white),
            ],
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.share, color: Colors.white),
              onPressed: () {},
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ← Owner Banner لو لفرد الأسرة
              if (record.isFamilyMember)
                Container(
                  width: double.infinity,
                  margin: EdgeInsets.only(bottom: 16),
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color:AppColors.blackColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color:AppColors.blackColor),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.family_restroom,
                          color: AppColors.whiteColor, size: 24),
                      SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("هذه الوصفة مكتوبة لـ:",
                              style: TextStyle(
                                  color: AppColors.whiteColor, fontSize: 15)),
                          Text(
                              record.patientName,
                              style: TextStyle(
                                color: AppColors.whiteColor,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              )),
                        ],
                      ),
                    ],
                  ),
                ),

              // Record Information Card
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.description_outlined,
                            color: AppColors.blueColor),
                        SizedBox(width: 8),
                        Text("Record Information",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            )),
                      ],
                    ),
                    Divider(height: 24),
                    _buildInfoRow(
                      icon: Icons.person_outline,
                      label: "Doctor",
                      value: "Dr. ${record.doctorName}",
                      extra: record.doctorSpecialization,
                    ),
                    SizedBox(height: 16),
                    _buildInfoRow(
                      icon: Icons.calendar_today_outlined,
                      label: "Date",
                      value: DateFormat('MMMM dd, yyyy').format(record.date),
                    ),
                    SizedBox(height: 16),
                    _buildInfoRow(
                      icon: Icons.access_time,
                      label: "Time",
                      value: DateFormat('hh:mm a').format(record.date),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 16),

              // Diagnosis Card
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.medical_information_outlined,
                            color: AppColors.blueColor, size: 20),
                        SizedBox(width: 8),
                        Text("Diagnosis / التشخيص",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            )),
                      ],
                    ),
                    SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                          record.diagnosis,
                          style: TextStyle(
                            color: Colors.blue.shade800,
                            fontSize: 13,
                            height: 1.5,
                          )),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 16),

              // Prescription Card
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.medication_outlined,
                            color: AppColors.greenColor),
                        SizedBox(width: 8),
                        Text("Prescription / الوصفة الطبية",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            )),
                      ],
                    ),
                    SizedBox(height: 12),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: NeverScrollableScrollPhysics(),
                      itemCount: record.medicines.length,
                      itemBuilder: (context, index) {
                        final medicine = record.medicines[index];
                        return _buildMedicineItem(
                          record: record,
                          medicineIndex: index,
                          name: medicine['name'] ?? '',
                          dose: medicine['dose'] ?? '',
                          timing: medicine['timing'] ?? '',
                          duration: medicine['duration'] ?? '',
                        );
                      },
                    ),
                  ],
                ),
              ),

              // Doctor's Notes
              if (record.notes.isNotEmpty) ...[
                SizedBox(height: 16),
                _buildCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.notes_outlined,
                              color: Colors.orange, size: 20),
                          SizedBox(width: 8),
                          Text("Doctor's Notes / ملاحظات الطبيب",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              )),
                        ],
                      ),
                      SizedBox(height: 12),
                      Text(
                          record.notes,
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 13,
                            height: 1.5,
                          )),
                    ],
                  ),
                ),
              ],

              SizedBox(height: 16),

              // Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: AppColors.blueColor),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      icon: Icon(Icons.download,
                          color: AppColors.blueColor),
                      label: Text("Download",
                          style: TextStyle(color: AppColors.blueColor)),
                      onPressed: () {},
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.blueColor,
                        padding: EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      icon: Icon(Icons.share, color: Colors.white),
                      label: Text("Share",
                          style: TextStyle(color: Colors.white)),
                      onPressed: () {},
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    String? subValue,
    String? extra,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.grey, size: 20),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(color: Colors.grey, fontSize: 12)),
              Text(value,
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14)),
              if (subValue != null)
                Text(subValue,
                    style: TextStyle(color: Colors.grey, fontSize: 12)),
              if (extra != null)
                Text(extra,
                    style: TextStyle(color: Colors.grey, fontSize: 12)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMedicineItem({
    required RecordModel record,
    required int medicineIndex,
    required String name,
    required String dose,
    required String timing,
    required String duration,
  }) {
    final timesPerDay =
        parseTimesPerDay(record.medicines[medicineIndex]);
    final durationDays = parseDurationDays(duration);

    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.medication,
                    color: Colors.red, size: 16),
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(name,
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          SizedBox(height: 8),
          _buildMedicineDetail("Dose:", dose),
          _buildMedicineDetail("Timing:", timing),
          _buildMedicineDetail("Duration:", duration),
          SizedBox(height: 8),
          FutureBuilder<Map<String, dynamic>?>(
            future: MedicationAdherenceService.instance.getLog(
              patientId: record.patientId,
              recordId: record.id,
              medicineIndex: medicineIndex,
            ),
            builder: (context, snap) {
              final totalTaken =
                  (snap.data?['totalTaken'] as num?)?.toInt() ?? 0;
              final expected = expectedDosesSoFar(
                startDate: record.date,
                durationDays: durationDays,
                timesPerDay: timesPerDay,
              );
              final pct = adherencePercent(
                totalTaken: totalTaken,
                expected: expected,
              );
              final color = pct >= 80
                  ? Colors.green
                  : pct >= 50
                      ? Colors.orange
                      : Colors.red;

              return Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                    horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.insights, size: 16, color: color),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        "التزام المريض: $pct%  ($totalTaken / $expected جرعة)",
                        style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMedicineDetail(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(color: Colors.grey, fontSize: 12)),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.w500, fontSize: 12)),
        ],
      ),
    );
  }
}