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
    final deepBlue = Color.lerp(AppColors.blueColor, Colors.black, 0.25)!;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.blueColor, deepBlue],
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: -35,
                    right: -30,
                    child: Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      MediaQuery.of(context).padding.top + 10,
                      16,
                      20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Material(
                              color: Colors.white.withValues(alpha: 0.18),
                              shape: const CircleBorder(),
                              child: InkWell(
                                onTap: () => Navigator.pop(context),
                                customBorder: const CircleBorder(),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.28),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.arrow_back_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "ابحث عن مريض",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    "بالاسم أو اسم المستخدم لإصدار روشتة",
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.10),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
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
                              hintStyle: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 13.5,
                              ),
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                color: AppColors.blueColor,
                              ),
                              suffixIcon: searchController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        color: Color(0xFF64748B),
                                        size: 20,
                                      ),
                                      onPressed: () {
                                        searchController.clear();
                                        setState(() {});
                                        context
                                            .read<SearchCubit>()
                                            .searchPatient('');
                                      },
                                    )
                                  : null,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 15),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          Expanded(
            child: BlocBuilder<SearchCubit, SearchState>(
              builder: (context, state) {
                if (state is SearchInitial) {
                  if (recentSearches.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 76,
                              height: 76,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE2E8F0),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.person_search_rounded,
                                size: 38,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              "ابحث عن مريض بالاسم أو الـ username",
                              style: TextStyle(
                                color: Color(0xFF0F172A),
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return _buildRecentSearches();
                }

                if (state is SearchLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state is SearchEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 76,
                            height: 76,
                            decoration: const BoxDecoration(
                              color: Color(0xFFE2E8F0),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.search_off_rounded,
                              size: 38,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            "لا يوجد مريض بهذا الاسم",
                            style: TextStyle(
                              color: Color(0xFF0F172A),
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                            ),
                          ),
                        ],
                      ),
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
                          style: const TextStyle(
                            color: Color(0xFF475569),
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          itemCount: state.patients.length,
                          itemBuilder: (context, index) {
                            final patient = state.patients[index];
                            return SearchPatientCard(
                              name: patient.name ?? '',
                              username: patient.username ?? '',
                              age: patient.age.toString(),
                              photoUrl: patient.photoUrl,
                              onSelect: () {
                                _saveRecentSearch(patient);
                                Navigator.pushNamed(
                                  context,
                                  WritePrescriptionScreen.route,
                                  arguments: patient,
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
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
                              AppColors.blueColor.withValues(alpha: 0.1),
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

