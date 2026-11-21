import 'dart:convert';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/search_patient_card.dart';
import 'package:shafy/WritePrescription/WritePrescriptionScreen.dart';
import 'package:shafy/features/view_model/search_cupit.dart';
import 'package:shafy/features/view_model/search_state.dart' hide SearchCubit;
import 'package:shafy/features/view_model/user_model.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SearchPatientScreen extends StatefulWidget {
  static const String route = "SearchPatientScreen";
  const SearchPatientScreen({super.key});

  @override
  State<SearchPatientScreen> createState() => _SearchPatientScreenState();
}

class _SearchPatientScreenState extends State<SearchPatientScreen> {
  final searchController = TextEditingController();
  List<Map<String, String>> recentSearches = [];

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'SearchPatientScreen',
      screenClass: 'SearchPatientScreen',
    );
    _loadRecentSearches();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString('recent_patient_searches') ?? '[]';
      final decoded = jsonDecode(data) as List;
      setState(() {
        recentSearches = decoded
            .map((e) => Map<String, String>.from(e as Map))
            .toList();
      });
    } catch (_) {}
  }

  Future<void> _saveRecentSearch(UserModel patient) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        recentSearches.removeWhere((s) => s['uid'] == patient.uid);
        recentSearches.insert(0, {
          'uid': patient.uid,
          'name': patient.name ?? '',
          'username': patient.username ?? '',
          'age': patient.age.toString(),
        });
        if (recentSearches.length > 5) recentSearches.removeLast();
      });
      await prefs.setString(
          'recent_patient_searches', jsonEncode(recentSearches));
    } catch (_) {}
  }

  Future<void> _removeRecentSearch(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() => recentSearches.removeWhere((s) => s['uid'] == uid));
      await prefs.setString(
          'recent_patient_searches', jsonEncode(recentSearches));
    } catch (_) {}
  }

  Future<void> _clearRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('recent_patient_searches');
      setState(() => recentSearches.clear());
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.only(
                top: AppSizes.h(2),
                bottom: AppSizes.h(2.5),
                left: AppSizes.w(4),
                right: AppSizes.w(4),
              ),
              decoration: BoxDecoration(
                color: AppColors.blueColor,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(AppSizes.radiusXXL),
                  bottomRight: Radius.circular(AppSizes.radiusXXL),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    child: Icon(Icons.arrow_back, color: Colors.white, size: AppSizes.iconMD),
                  ),
                  SizedBox(height: AppSizes.h(1.5)),
                  Text("Search Patient", style: AppStyles.semi20white),
                  Text("ابحث عن مريض", style: AppStyles.w800white),
                  SizedBox(height: AppSizes.h(1.5)),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppSizes.radiusXL),
                    ),
                    child: TextField(
                      controller: searchController,
                      keyboardType: TextInputType.text,
                      onChanged: (value) {
                        setState(() {});
                        context.read<SearchCubit>().searchPatient(value);
                      },
                      decoration: InputDecoration(
                        hintText: "ابحث بالاسم أو الـ username...",
                        prefixIcon: Icon(Icons.search, color: Colors.grey, size: AppSizes.iconMD),
                        suffixIcon: searchController.text.isNotEmpty
                            ? IconButton(
                          icon: Icon(Icons.clear, color: Colors.grey, size: AppSizes.iconMD),
                          onPressed: () {
                            searchController.clear();
                            setState(() {});
                            context.read<SearchCubit>().searchPatient('');
                          },
                        )
                            : null,
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: AppSizes.spaceLG),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            AppSpacing.hMD,

            Expanded(
              child: BlocBuilder<SearchCubit, SearchState>(
                builder: (context, state) {
                  if (state is SearchInitial) {
                    if (recentSearches.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search,
                                size: 60, color: Colors.grey.shade300),
                            AppSpacing.hLG,
                            Text("ابحث عن مريض بالاسم أو الـ username",
                                style: AppStyles.w800grey,
                                textAlign: TextAlign.center),
                          ],
                        ),
                      );
                    }
                    return _buildRecentSearches();
                  }

                  if (state is SearchLoading) {
                    return Center(child: CircularProgressIndicator());
                  }

                  if (state is SearchEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.search_off,
                              size: 60, color: Colors.grey),
                          AppSpacing.hLG,
                          Text("لا يوجد مريض بهذا الاسم",
                              style: AppStyles.w800grey),
                        ],
                      ),
                    );
                  }

                  if (state is SearchSuccess) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                              "وجدنا ${state.patients.length} مريض",
                              style: AppStyles.w800grey),
                        ),
                        AppSpacing.hSM,
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            itemCount: state.patients.length,
                            itemBuilder: (context, index) {
                              final patient = state.patients[index];
                              return SearchPatientCard(
                                name: patient.name ?? '',
                                username: patient.username ?? '',
                                age: patient.age.toString(),
                                photoUrl: patient.photoUrl,
                                onSelect: () {
                                  Navigator.pushNamed(
                                    context,
                                    WritePrescriptionScreen.route,
                                    arguments: patient, // ← UserModel كامل
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  }

                  return SizedBox();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentSearches() {
    return Padding(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("عمليات البحث الأخيرة",
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: AppSizes.md)),
              TextButton(
                onPressed: _clearRecentSearches,
                child: Text("مسح الكل",
                    style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
          AppSpacing.hSM,
          Wrap(
            spacing: AppSizes.spaceSM,
            runSpacing: AppSizes.spaceSM,
            children: recentSearches.map((search) =>
                GestureDetector(
                  onTap: () {
                    searchController.text = search['username'] ?? '';
                    setState(() {});
                    context.read<SearchCubit>()
                        .searchPatient(search['username'] ?? '');
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceSM),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppSizes.radiusXL),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: AppSizes.avatarSM / 2,
                          backgroundColor:
                          AppColors.blueColor.withOpacity(0.1),
                          child: Icon(Icons.person,
                              color: AppColors.blueColor, size: AppSizes.sm),
                        ),
                        AppSpacing.wSM,
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(search['name'] ?? '',
                                style: TextStyle(
                                    fontSize: AppSizes.sm,
                                    fontWeight: FontWeight.bold)),
                            Text("@${search['username'] ?? ''}",
                                style: TextStyle(
                                    fontSize: AppSizes.xs, color: Colors.grey)),
                          ],
                        ),
                        AppSpacing.wXS,
                        GestureDetector(
                          onTap: () =>
                              _removeRecentSearch(search['uid'] ?? ''),
                          child: Icon(Icons.close,
                              size: AppSizes.sm, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                )).toList(),
          ),
        ],
      ),
    );
  }
}

