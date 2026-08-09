import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/view_model/medical_profile_state.dart';
import '../../utils/Colors.dart';
import '../../utils/app_Styles.dart';

class DoctorViewPatientProfileScreen extends StatefulWidget {
  static const String route = "DoctorViewPatientProfileScreen";
  const DoctorViewPatientProfileScreen({super.key});

  @override
  State<DoctorViewPatientProfileScreen> createState() =>
      _DoctorViewPatientProfileScreenState();
}

class _DoctorViewPatientProfileScreenState
    extends State<DoctorViewPatientProfileScreen> {

  bool _loaded = false;
  String? patientName;
  String? patientPhotoUrl;
  bool _loadingPatientInfo = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;

      final patientId =
      ModalRoute.of(context)!.settings.arguments as String;

      context.read<MedicalProfileCubit>()
          .getPatientMedicalProfile(patientId);

      // ← جيب بيانات المريض (الاسم والصورة) من users
      _fetchPatientInfo(patientId);
    }
  }

  Future<void> _fetchPatientInfo(String patientId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(patientId)
          .get();
      if (doc.exists && mounted) {
        setState(() {
          patientName = doc.data()?['name'];
          patientPhotoUrl = doc.data()?['photoUrl'];
          _loadingPatientInfo = false;
        });
      } else {
        if (mounted) setState(() => _loadingPatientInfo = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loadingPatientInfo = false);
    }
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
              Text("Patient Profile", style: AppStyles.semi20white),
              Text("الملف الطبي للمريض", style: AppStyles.w800white),
            ],
          ),
        ),
        body: BlocBuilder<MedicalProfileCubit, MedicalProfileState>(
          builder: (context, state) {
            if (state is MedicalProfileLoading) {
              return Center(child: CircularProgressIndicator());
            }

            if (state is MedicalProfileError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // ← صورة المريض هنا في حالة الخطأ كمان
                    CircleAvatar(
                      radius: 45,
                      backgroundColor: Colors.white,
                      backgroundImage: patientPhotoUrl != null
                          ? NetworkImage(patientPhotoUrl!)
                          : null,
                      child: patientPhotoUrl == null
                          ? Icon(Icons.person,
                          color: AppColors.blueColor, size: 50)
                          : null,
                    ),
                    SizedBox(height: 12),
                    if (patientName != null)
                      Text(patientName!,
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                    SizedBox(height: 16),
                    Icon(Icons.medical_information_outlined,
                        size: 60, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      "المريض لم يكمل ملفه الطبي بعد",
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              );
            }

            if (state is MedicalProfileSuccess) {
              final profile = state.profile;
              return SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    // ← Header بصورة واسم المريض
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 45,
                            backgroundColor: Colors.grey.shade200,
                            backgroundImage: patientPhotoUrl != null
                                ? NetworkImage(patientPhotoUrl!)
                                : null,
                            child: patientPhotoUrl == null
                                ? Icon(Icons.person,
                                color: AppColors.blueColor, size: 50)
                                : null,
                          ),
                          SizedBox(height: 10),
                          if (patientName != null)
                            Text(patientName!,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                )),
                        ],
                      ),
                    ),

                    SizedBox(height: 16),

                    _buildCard(
                      title: "البيانات الأساسية",
                      icon: Icons.person_outline,
                      color: AppColors.blueColor,
                      children: [
                        _buildInfoRow("الجنس",
                            profile.gender == 'male' ? 'ذكر' : 'أنثى'),
                        _buildInfoRow("فصيلة الدم", profile.bloodType),
                        _buildInfoRow("الطول", "${profile.height} cm"),
                        _buildInfoRow("الوزن", "${profile.weight} kg"),
                        _buildInfoRow("هاتف الطوارئ",
                            profile.emergencyPhone),
                      ],
                    ),
                    SizedBox(height: 16),
                    _buildListCard(
                      title: "الأمراض المزمنة",
                      icon: Icons.monitor_heart_outlined,
                      color: Colors.red,
                      items: profile.chronicDiseases,
                      emptyText: "لا يوجد أمراض مزمنة",
                    ),
                    SizedBox(height: 16),
                    _buildListCard(
                      title: "الحساسية من الأدوية ⚠️",
                      icon: Icons.warning_amber_outlined,
                      color: Colors.orange,
                      items: profile.drugAllergies,
                      emptyText: "لا يوجد حساسية",
                      important: true,
                    ),
                    SizedBox(height: 16),
                    _buildListCard(
                      title: "الأدوية الدائمة",
                      icon: Icons.medication_outlined,
                      color: AppColors.greenColor,
                      items: profile.permanentMeds,
                      emptyText: "لا يوجد أدوية دائمة",
                    ),
                    SizedBox(height: 16),
                    _buildListCard(
                      title: "العمليات الجراحية",
                      icon: Icons.local_hospital_outlined,
                      color: Colors.purple,
                      items: profile.surgeries,
                      emptyText: "لا يوجد عمليات",
                    ),
                  ],
                ),
              );
            }

            return SizedBox();
          },
        ),
      ),
    );
  }

  Widget _buildCard({
    required String title,
    required IconData icon,
    required Color color,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              SizedBox(width: 8),
              Text(title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: color,
                  )),
            ],
          ),
          Divider(height: 24),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(color: Colors.grey, fontSize: 13)),
          Text(value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
              )),
        ],
      ),
    );
  }

  Widget _buildListCard({
    required String title,
    required IconData icon,
    required Color color,
    required List<String> items,
    required String emptyText,
    bool important = false,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: important && items.isNotEmpty
            ? Colors.orange.shade50
            : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: important && items.isNotEmpty
            ? Border.all(color: Colors.orange.shade300)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              SizedBox(width: 8),
              Text(title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: color,
                  )),
            ],
          ),
          SizedBox(height: 12),
          if (items.isEmpty)
            Text(emptyText,
                style: TextStyle(color: Colors.grey, fontSize: 13))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: items.map((item) => Container(
                padding: EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: color.withOpacity(0.3)),
                ),
                child: Text(item,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    )),
              )).toList(),
            ),
        ],
      ),
    );
  }
}