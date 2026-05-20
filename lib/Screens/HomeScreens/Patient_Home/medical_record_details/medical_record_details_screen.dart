import 'package:flutter/material.dart';
import '../../../../utils/Colors.dart';
import '../../../../utils/app_Styles.dart';

class MedicalRecordDetailsScreen extends StatelessWidget {
  static const String route = "MedicalRecordDetailsScreen";

  const MedicalRecordDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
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

              // Record Information Card
              buildCard(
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

                    // Doctor
                    _buildInfoRow(
                      icon: Icons.person_outline,
                      label: "Doctor",
                      value: "Dr. Ahmed Mohamed",
                      subValue: "د. أحمد محمد",
                      extra: "Cardiologist",
                    ),
                    SizedBox(height: 16),

                    // Date
                    _buildInfoRow(
                      icon: Icons.calendar_today_outlined,
                      label: "Date",
                      value: "March 28, 2024",
                    ),
                    SizedBox(height: 16),

                    // Time
                    _buildInfoRow(
                      icon: Icons.access_time,
                      label: "Time",
                      value: "10:30 AM",
                    ),
                  ],
                ),
              ),

              SizedBox(height: 16),

              // Diagnosis Card
              buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Diagnosis / التشخيص",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        )),
                    SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        "Patient presents with symptoms of common cold including mild fever, sore throat, and runny nose. Recommended rest and prescribed medications.",
                        style: TextStyle(
                          color: Colors.blue.shade800,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 16),

              // Prescription Card
              buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.link, color: AppColors.greenColor),
                        SizedBox(width: 8),
                        Text("Prescription / الوصفة الطبية",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            )),
                      ],
                    ),
                    SizedBox(height: 12),

                    // Medicine List
                    _buildMedicineItem("Paracetamol", "باراسيتامول",
                        "500mg", "3 times a day", "7 days"),
                    _buildMedicineItem("Amoxicillin", "أموكسيسيلين",
                        "250mg", "2 times a day", "5 days"),
                    _buildMedicineItem("Vitamin C", "فيتامين سي",
                        "1000mg", "Once daily", "14 days"),
                  ],
                ),
              ),

              SizedBox(height: 16),

              // Doctor's Notes Card
              buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Doctor's Notes / ملاحظات الطبيب",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        )),
                    SizedBox(height: 12),
                    Text(
                      "Patient advised to drink plenty of fluids, get adequate rest, and avoid cold exposure. Return if fever exceeds 38.5°C or symptoms worsen.",
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 16),

              // Download + Share Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: AppColors.blueColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: Icon(Icons.download, color: AppColors.blueColor),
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
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: Icon(Icons.share, color: Colors.white),
                      label: Text("Share",
                          style: TextStyle(color: Colors.white)),
                      onPressed: () {},
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper Widgets
  Widget buildCard({required Widget child}) {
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
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(color: Colors.grey, fontSize: 12)),
            Text(value,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                )),
            if (subValue != null)
              Text(subValue,
                  style: TextStyle(color: Colors.grey, fontSize: 12)),
            if (extra != null)
              Text(extra,
                  style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      ],
    );
  }

  Widget _buildMedicineItem(String name, String nameAr,
      String dose, String timing, String duration) {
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(nameAr,
                      style: TextStyle(
                        color: AppColors.greenColor,
                        fontSize: 12,
                      )),
                ],
              ),
            ],
          ),
          SizedBox(height: 8),
          _buildMedicineDetail("Dose:", dose),
          _buildMedicineDetail("Timing:", timing),
          _buildMedicineDetail("Duration:", duration),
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
                fontWeight: FontWeight.w500,
                fontSize: 12,
              )),
        ],
      ),
    );
  }
}