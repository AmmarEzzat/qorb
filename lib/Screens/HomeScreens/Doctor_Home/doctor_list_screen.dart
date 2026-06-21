// lib/Screens/doctors/doctors_list_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_card.dart';
import 'package:shafy/features/appointments/view_model/appointments_cupit.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/specializations.dart';

import 'doctor_details_screen.dart';

class DoctorsListScreen extends StatefulWidget {
  static const String route = "DoctorsListScreen";
  const DoctorsListScreen({super.key});

  @override
  State<DoctorsListScreen> createState() => _DoctorsListScreenState();
}

class _DoctorsListScreenState extends State<DoctorsListScreen> {
  final searchController = TextEditingController();
  List<UserModel> allDoctors = [];
  List<UserModel> filteredDoctors = [];
  List<String> specializations = [];
  String selectedSpec = "الكل";
  bool isLoading = true;
  List<String> get categories =>
      AppSpecializations.byCategory.keys.toList();
  @override
  void initState() {
    super.initState();
    _loadDoctors();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDoctors() async {
    setState(() => isLoading = true);
    try {


      final result = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'doctor')
          .get(GetOptions(source: Source.server));

      final doctors = result.docs
          .map((doc) => UserModel.fromJson(doc.data(), doc.id))
          .toList();



      setState(() {
        allDoctors = doctors;
        filteredDoctors = doctors;

        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  void _filter() {
    final query = searchController.text.toLowerCase().trim();
    setState(() {
      filteredDoctors = allDoctors.where((d) {
        final matchSearch = query.isEmpty ||
            (d.name ?? '').toLowerCase().contains(query) ||
            (d.specialization ?? '').toLowerCase().contains(query);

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
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        body: Column(
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: EdgeInsets.only(
                top: height * 0.025,
                bottom: height * 0.025,
                left: width * 0.04,
                right: width * 0.04,
              ),
              decoration: BoxDecoration(
                color: AppColors.greenColor,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    child: Icon(Icons.arrow_back,
                        color: Colors.white, size: 26),
                  ),
                  SizedBox(height: 12),
                  Text("أطباء شافي", style: AppStyles.semi20white),
                  Text("ابحث عن طبيبك",
                      style: AppStyles.w800white),
                  SizedBox(height: 12),

                  // Search Bar
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: TextField(
                      controller: searchController,
                      onChanged: (_) => _filter(),
                      decoration: InputDecoration(
                        hintText: "ابحث بالاسم أو التخصص...",
                        prefixIcon: Icon(Icons.search,
                            color: Colors.grey),
                        suffixIcon: searchController.text.isNotEmpty
                            ? IconButton(
                            icon: Icon(Icons.clear, color: Colors.grey),
                            onPressed: () {
                              searchController.clear();
                              _filter();
                            })
                            : null,
                        border: InputBorder.none,
                        contentPadding:
                        EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Specialization Filter
            SizedBox(
              height: 48,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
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
                      margin: EdgeInsets.only(right: 8),
                      padding: EdgeInsets.symmetric(
                          horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.greenColor : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: isSelected
                                ? AppColors.greenColor
                                : Colors.grey.shade300),
                      ),
                      child: Text(spec,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white : Colors.grey,
                            fontSize: 12,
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
                  horizontal: 16, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("${filteredDoctors.length} طبيب",
                      style: TextStyle(
                          color: Colors.grey, fontSize: 12)),
                  TextButton.icon(
                    onPressed: _loadDoctors,
                    icon: Icon(Icons.refresh,
                        size: 16, color: AppColors.greenColor),
                    label: Text("تحديث",
                        style: TextStyle(
                            color: AppColors.greenColor,
                            fontSize: 12)),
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
                        size: 60, color: Colors.grey.shade300),
                    SizedBox(height: 16),
                    Text("لا يوجد أطباء",
                        style: TextStyle(color: Colors.grey)),
                  ],
                ),
              )
                  : RefreshIndicator(
                onRefresh: _loadDoctors,
                child: ListView.builder(
                  padding: EdgeInsets.symmetric(
                      horizontal: 16, vertical: 4),
                  itemCount: filteredDoctors.length,
                  // ← هنا كان الخطأ
                  // itemBuilder يجب إنه يكون جوا الـ ListView.builder
                  itemBuilder: (context, index) {
                    final doctor = filteredDoctors[index];
                    return DoctorCard(  doctor: doctor,
                      index: index,);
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


