// lib/Screens/organization/browse_organizations_screen.dart
//
// خطوة 1: كل المؤسسات الطبية المتاحة على قُرب.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:shafy/Screens/organization/browse_branches_screen.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/widget/empty_state_widget.dart';

class BrowseOrganizationsScreen extends StatefulWidget {
  static const String route = "BrowseOrganizationsScreen";
  const BrowseOrganizationsScreen({super.key});

  @override
  State<BrowseOrganizationsScreen> createState() => _BrowseOrganizationsScreenState();
}

class _BrowseOrganizationsScreenState extends State<BrowseOrganizationsScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'BrowseOrganizationsScreen',
      screenClass: 'BrowseOrganizationsScreen',
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          backgroundColor: AppColors.greenColor,
          iconTheme: const IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Text("المؤسسات الطبية", style: AppStyles.semi20white),
        ),
        body: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('organizations').limit(25).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return const EmptyStateWidget(
                icon: Icons.error_outline,
                title: "تعذر التحميل",
                message: "حدث خطأ أثناء تحميل المؤسسات الطبية، يرجى إعادة المحاولة.",
              );
            }
            final docs = (snapshot.data?.docs ?? [])
                .where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return data['isApproved'] == true && data['isActive'] != false;
                })
                .toList();

            if (docs.isEmpty) {
              return const EmptyStateWidget(
                icon: Icons.business_outlined,
                title: "لا توجد مؤسسات طبية معتمدة حالياً",
                message: "ستظهر جميع المستشفيات والمراكز الطبية المعتمدة هنا فور قبولها.",
              );
            }

            return ListView(
              padding: AppSpacing.cardPadding,
              children: docs.map((doc) {
                final o = doc.data() as Map<String, dynamic>;
                return Container(
                  margin: AppSpacing.cardMarginBottom,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.greenColor.withOpacity(0.1),
                      child: Icon(Icons.local_hospital_outlined, color: AppColors.greenColor),
                    ),
                    title: Text(o['name'] ?? '',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        BrowseBranchesScreen.route,
                        arguments: {'organizationId': doc.id, 'organizationName': o['name']},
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
