// lib/Screens/organization/browse_clinics_screen.dart
//
// خطوة 3: عيادات فرع معين، ظاهر جنب كل واحدة كام دكتور شغال فيها.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:shafy/Screens/organization/browse_clinic_doctors_screen.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/widget/empty_state_widget.dart';

class BrowseClinicsScreen extends StatefulWidget {
  static const String route = "BrowseClinicsScreen";
  const BrowseClinicsScreen({super.key});

  @override
  State<BrowseClinicsScreen> createState() => _BrowseClinicsScreenState();
}

class _BrowseClinicsScreenState extends State<BrowseClinicsScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'BrowseClinicsScreen',
      screenClass: 'BrowseClinicsScreen',
    );
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    final branchId = args['branchId'] as String;
    final branchName = args['branchName'] as String? ?? 'الفرع';

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: AppColors.greenColor,
          iconTheme: const IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Text(branchName, style: AppStyles.semi20white),
        ),
        body: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('clinics')
              .where('branchId', isEqualTo: branchId)
              .limit(25)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return const EmptyStateWidget(
                icon: Icons.error_outline,
                title: "تعذر التحميل",
                message: "حدث خطأ أثناء تحميل العيادات، يرجى إعادة المحاولة.",
              );
            }
            final docs = snapshot.data?.docs ?? [];
            if (docs.isEmpty) {
              return const EmptyStateWidget(
                icon: Icons.local_hospital_outlined,
                title: "لا توجد عيادات مسجلة",
                message: "لم يتم إضافة أية عيادات لهذا الفرع بعد.",
              );
            }

            return ListView(
              padding: AppSpacing.cardPadding,
              children: docs.map((doc) {
                final c = doc.data() as Map<String, dynamic>;
                return Container(
                  margin: AppSpacing.cardMarginBottom,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.greenColor.withOpacity(0.1),
                      child: Icon(Icons.medical_services_outlined,
                          color: AppColors.greenColor),
                    ),
                    title: Text(c['specialtyName'] ?? '',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        BrowseClinicDoctorsScreen.route,
                        arguments: {'clinicId': doc.id, 'clinicName': c['specialtyName']},
                      );
                    },
                  ),
                );
              }).toList(),
            );
          },
        ),
      ),
    );
  }
}
