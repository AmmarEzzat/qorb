import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_card.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/specializations.dart';

class DoctorsListScreen extends StatefulWidget {
  static const String route = "DoctorsListScreen";
  const DoctorsListScreen({super.key});

  @override
  State<DoctorsListScreen> createState() => _DoctorsListScreenState();
}

class _DoctorsListScreenState extends State<DoctorsListScreen> {
  final searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  DocumentSnapshot? _lastDocument;
  List<UserModel> allDoctors = [];
  List<UserModel> filteredDoctors = [];
  String selectedSpec = "الكل";
  bool isLoading = true;
  bool isMoreLoading = false;
  bool hasMore = true;
  bool selectMode = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map && args['selectMode'] == true) {
      selectMode = true;
    }
  }

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'DoctorsListScreen',
      screenClass: 'DoctorsListScreen',
    );
    _scrollController.addListener(_onScroll);
    _loadDoctors();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200 &&
        !isMoreLoading &&
        hasMore &&
        !isLoading &&
        searchController.text.trim().isEmpty) {
      _loadMoreDoctors();
    }
  }

  String _normalizeText(String text) {
    return text
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[أإآ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll(RegExp(r'[\u064B-\u0652]'), '');
  }

  Future<void> _loadDoctors() async {
    setState(() {
      isLoading = true;
      hasMore = true;
      _lastDocument = null;
    });
    try {
      var query = FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'doctor')
          .limit(15);

      var result = await query.get();

      if (result.docs.isEmpty) {
        query = FirebaseFirestore.instance
            .collection('users')
            .where('role', isEqualTo: 'Doctor')
            .limit(15);
        result = await query.get();
      }

      var doctors = result.docs
          .where((doc) => doc.data()['isDeleted'] != true)
          .map((doc) => UserModel.fromJson(doc.data(), doc.id))
          .where((d) =>
              d.listedInDoctorSearch != false &&
              d.organizationId == null &&
              d.isApproved == true &&
              d.isActive != false &&
              d.subscriptionActive != false)
          .toList();

      if (result.docs.isNotEmpty) {
        _lastDocument = result.docs.last;
      }
      hasMore = result.docs.length >= 15;

      setState(() {
        allDoctors = doctors;
        isLoading = false;
      });

      _filter();
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("تعذر تحميل الأطباء: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _loadMoreDoctors() async {
    if (isMoreLoading || !hasMore || _lastDocument == null) return;
    setState(() => isMoreLoading = true);

    try {
      var query = FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'doctor')
          .startAfterDocument(_lastDocument!)
          .limit(15);

      var result = await query.get();

      if (result.docs.isEmpty) {
        query = FirebaseFirestore.instance
            .collection('users')
            .where('role', isEqualTo: 'Doctor')
            .startAfterDocument(_lastDocument!)
            .limit(15);
        result = await query.get();
      }

      var newDoctors = result.docs
          .where((doc) => doc.data()['isDeleted'] != true)
          .map((doc) => UserModel.fromJson(doc.data(), doc.id))
          .where((d) =>
              d.listedInDoctorSearch != false &&
              d.organizationId == null &&
              d.isApproved == true &&
              d.isActive != false &&
              d.subscriptionActive != false)
          .toList();

      if (result.docs.isNotEmpty) {
        _lastDocument = result.docs.last;
      }
      hasMore = result.docs.length >= 15;

      setState(() {
        allDoctors.addAll(newDoctors);
        isMoreLoading = false;
      });

      _filter();
    } catch (_) {
      setState(() => isMoreLoading = false);
    }
  }

  void _filter() {
    final query = _normalizeText(searchController.text);
    setState(() {
      filteredDoctors = allDoctors.where((d) {
        final matchSearch = query.isEmpty ||
            _normalizeText(d.name ?? '').contains(query) ||
            _normalizeText(d.specialization ?? '').contains(query) ||
            (d.phone ?? '').contains(query);

        bool matchSpec = selectedSpec == "الكل";
        if (!matchSpec) {
          final catSpecs =
              AppSpecializations.byCategory[selectedSpec] ?? [];
          matchSpec = catSpecs.contains(d.specialization);
        }

        return matchSearch && matchSpec;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    AppLocalizations  l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        body: Column(
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: EdgeInsets.only(
                top: AppSizes.h(2.5),
                bottom: AppSizes.h(2.5),
                left: AppSizes.w(4),
                right: AppSizes.w(4),
              ),
              decoration: BoxDecoration(
                color: AppColors.greenColor,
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
                    child: Icon(Icons.arrow_back,
                        color: Colors.white, size: AppSizes.iconLG),
                  ),
                  AppSpacing.hMD,
                  Text(l10n.qorbdoctors, style: AppStyles.semi20white),
                  Text("ابحث عن طبيبك", style: AppStyles.w800white),
                  AppSpacing.hMD,
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppSizes.radiusXL),
                    ),
                    child: TextField(
                      controller: searchController,
                      keyboardType: TextInputType.text,
                      onChanged: (_) => _filter(),
                      decoration: InputDecoration(
                        hintText: "ابحث بالاسم أو التخصص...",
                        prefixIcon: Icon(Icons.search,
                            color: Colors.grey),
                        suffixIcon: searchController.text.isNotEmpty
                            ? IconButton(
                            icon: Icon(Icons.clear,
                                color: Colors.grey),
                            onPressed: () {
                              searchController.clear();
                              _filter();
                            })
                            : null,
                        border: InputBorder.none,
                        contentPadding:
                        EdgeInsets.symmetric(vertical: AppSizes.spaceLG),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Filter
            SizedBox(
              height: AppSizes.btnSM,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(
                    horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceXS),
                itemCount:
                AppSpecializations.byCategory.keys.length + 1,
                itemBuilder: (context, index) {
                  final spec = index == 0
                      ? "الكل"
                      : AppSpecializations.byCategory.keys
                      .elementAt(index - 1);
                  final isSelected = selectedSpec == spec;
                  return GestureDetector(
                    onTap: () {
                      setState(() => selectedSpec = spec);
                      _filter();
                    },
                    child: Container(
                      margin: EdgeInsets.only(right: AppSizes.spaceSM),
                      padding: EdgeInsets.symmetric(
                          horizontal: AppSizes.spaceLG, vertical: AppSizes.spaceXS),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.greenColor : Colors.white,
                        borderRadius: BorderRadius.circular(AppSizes.radiusXL),
                        border: Border.all(
                            color: isSelected
                                ? AppColors.greenColor
                                : Colors.grey.shade300),
                      ),
                      child: Text(spec,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white : Colors.grey,
                            fontSize: AppSizes.sm,
                            fontWeight: isSelected
                                ? FontWeight.bold : FontWeight.normal,
                          )),
                    ),
                  );
                },
              ),
            ),

            // Count
            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: AppSizes.spaceLG, vertical: AppSizes.spaceXS),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("${filteredDoctors.length} طبيب",
                      style: TextStyle(
                          color: Colors.grey, fontSize: AppSizes.sm)),
                  TextButton.icon(
                    onPressed: _loadDoctors,
                    icon: Icon(Icons.refresh,
                        size: AppSizes.iconSM, color: AppColors.greenColor),
                    label: Text("تحديث",
                        style: TextStyle(
                            color: AppColors.greenColor,
                            fontSize: AppSizes.sm)),
                  ),
                ],
              ),
            ),

            // List
            Expanded(
              child: isLoading
                  ? Center(child: CircularProgressIndicator())
                  : filteredDoctors.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.search_off,
                        size: 60,
                        color: Colors.grey.shade300),
                    AppSpacing.hLG,
                    Text("لا يوجد أطباء",
                        style: TextStyle(color: Colors.grey)),
                  ],
                ),
              )
                  : RefreshIndicator(
                onRefresh: _loadDoctors,
                child: ListView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.symmetric(
                      horizontal: AppSizes.spaceLG, vertical: AppSizes.spaceXS),
                  itemCount: filteredDoctors.length + (isMoreLoading ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == filteredDoctors.length) {
                      return Padding(
                        padding: EdgeInsets.all(AppSizes.spaceMD),
                        child: const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    }
                    final doctor = filteredDoctors[index];
                    return DoctorCard(
                      doctor: doctor,
                      index: index,
                      selectMode: selectMode,
                      onSelect: (selected) {
                        Navigator.pop(context, selected);
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
