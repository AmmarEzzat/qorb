// lib/Screens/organization/browse_branches_screen.dart
//
// خطوة 2: فروع مؤسسة معينة.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:shafy/Screens/organization/browse_clinics_screen.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/widget/empty_state_widget.dart';

class BrowseBranchesScreen extends StatefulWidget {
  static const String route = "BrowseBranchesScreen";
  const BrowseBranchesScreen({super.key});

  @override
  State<BrowseBranchesScreen> createState() => _BrowseBranchesScreenState();
}

class _BrowseBranchesScreenState extends State<BrowseBranchesScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'BrowseBranchesScreen',
      screenClass: 'BrowseBranchesScreen',
    );
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    final organizationId = args['organizationId'] as String;
    final organizationName = args['organizationName'] as String? ?? 'المؤسسة';

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: AppColors.greenColor,
          iconTheme: const IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Text(organizationName, style: AppStyles.semi20white),
        ),
        body: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('branches')
              .where('organizationId', isEqualTo: organizationId)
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
                message: "حدث خطأ أثناء تحميل الفروع، يرجى الفحص وإعادة المحاولة.",
              );
            }
            final docs = snapshot.data?.docs ?? [];
            if (docs.isEmpty) {
              return const EmptyStateWidget(
                icon: Icons.store_outlined,
                title: "لا توجد فروع مسجلة",
                message: "لم يتم إضافة أية فروع لهذه المؤسسة الطبية بعد.",
              );
            }

            return ListView(
              padding: AppSpacing.cardPadding,
              children: docs.map((doc) {
                final b = doc.data() as Map<String, dynamic>;
                return Container(
                  margin: AppSpacing.cardMarginBottom,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.greenColor.withOpacity(0.1),
                      child: Icon(Icons.store_outlined, color: AppColors.greenColor),
                    ),
                    title: Text(b['name'] ?? '',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(b['address'] ?? '',
                        style: TextStyle(color: Colors.grey.shade600)),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        BrowseClinicsScreen.route,
                        arguments: {'branchId': doc.id, 'branchName': b['name']},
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
