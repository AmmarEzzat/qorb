import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../WritePrescription/WritePrescriptionScreen.dart';
import '../../../features/view_model/search_cupit.dart';
import '../../../features/view_model/search_state.dart' hide SearchCubit;

import '../../../utils/Colors.dart';
import '../../../utils/app_Styles.dart';


class SearchPatientScreen extends StatefulWidget {
  static const String route = "SearchPatientScreen";

  const SearchPatientScreen({super.key});

  @override
  State<SearchPatientScreen> createState() => _SearchPatientScreenState();
}

class _SearchPatientScreenState extends State<SearchPatientScreen> {
  final searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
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
                top: height * 0.02,
                bottom: height * 0.025,
                left: width * 0.04,
                right: width * 0.04,
              ),
              decoration: BoxDecoration(
                color: AppColors.blueColor,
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
                    child: Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  SizedBox(height: height * 0.015),
                  Text("Search Patient", style: AppStyles.semi20white),
                  Text("ابحث عن مريض", style: AppStyles.w800white),
                  SizedBox(height: height * 0.015),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: TextField(
                      controller: searchController,
                      onChanged: (value) {
                        context.read<SearchCubit>().searchPatient(value);
                      },
                      decoration: InputDecoration(
                        hintText: "Search by username...",
                        prefixIcon: Icon(Icons.search, color: Colors.grey),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: height * 0.02),

            // Results
            Expanded(
              child: BlocBuilder<SearchCubit, SearchState>(
                builder: (context, state) {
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
                          SizedBox(height: 16),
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
                          padding: EdgeInsets.symmetric(
                              horizontal: width * 0.05),
                          child: Text(
                            "Found ${state.patients.length} patients",
                            style: AppStyles.w800grey,
                          ),
                        ),
                        SizedBox(height: height * 0.01),
                        Expanded(
                          child: ListView.builder(
                            padding: EdgeInsets.symmetric(
                                horizontal: width * 0.05),
                            itemCount: state.patients.length,
                            itemBuilder: (context, index) {
                              final patient = state.patients[index];
                              return SearchPatientCard(
                                name: patient.name,
                                nameAr: patient.name,
                                username: patient.username ?? '',
                                age: patient.age,
                                onSelect: () {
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

                  // Initial State
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search, size: 60, color: Colors.grey),
                        SizedBox(height: 16),
                        Text("ابحث عن مريض بالـ username",
                            style: AppStyles.w800grey),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Search Patient Card
class SearchPatientCard extends StatelessWidget {
  final String name;
  final String nameAr;
  final String username;
  final String age;
  final VoidCallback onSelect;

  const SearchPatientCard({
    super.key,
    required this.name,
    required this.nameAr,
    required this.username,
    required this.age,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: Colors.grey.shade200,
            child: Icon(Icons.person, color: Colors.grey),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    )),
                Text(nameAr,
                    style: TextStyle(color: Colors.grey, fontSize: 13)),
                Row(
                  children: [
                    Text(username,
                        style: TextStyle(
                          color: AppColors.blueColor,
                          fontSize: 12,
                        )),
                    SizedBox(width: 8),
                    Text("Age: $age",
                        style: TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.blueColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: onSelect,
            child: Text("Select",
                style: TextStyle(color: Colors.white)),
          ),

        ],
      ),
    );
  }

}