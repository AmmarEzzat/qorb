import 'package:flutter/material.dart';
import '../../../WritePrescription/WritePrescriptionScreen.dart';
import '../../../utils/Colors.dart';
import '../../../utils/app_Styles.dart';
import '../../../widget/custom_text_field.dart';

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
                  // Back Button
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    child: Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  SizedBox(height: height * 0.015),
                  Text("Search Patient", style: AppStyles.semi20white),
                  Text("ابحث عن مريض", style: AppStyles.w800white),
                  SizedBox(height: height * 0.015),
                  // Search Bar
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: CustomTextField(borderColor: AppColors.whiteColor,
                      controller: searchController,
                      hintText: "Search by username...",
                      prefixIcon: Icon(Icons.search, color: Colors.grey),
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: height * 0.02),

            // Results Count
            Padding(
              padding: EdgeInsets.symmetric(horizontal: width * 0.05),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Found 2 patients",
                  style: AppStyles.w800grey,
                ),
              ),
            ),

            SizedBox(height: height * 0.01),

            // Results List
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.symmetric(horizontal: width * 0.05),
                itemCount: 2,
                itemBuilder: (context, index) {
                  return SearchPatientCard(
                    name: index == 0 ? "Sara Mohamed" : "Mona Ahmed",
                    nameAr: index == 0 ? "سارة محمد" : "منى أحمد",
                    username: index == 0 ? "@sara_m" : "@mona_a",
                    age: index == 0 ? "28" : "39",
                    onSelect: () {

                      setState(() {

                      });

                    },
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
          // Avatar
          CircleAvatar(
            radius: 25,
            backgroundColor: Colors.grey.shade200,
            child: Icon(Icons.person, color: Colors.grey),
          ),
          SizedBox(width: 12),
          // Info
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
          // Select Button
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.blueColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: (){
              Navigator.pushNamed(context, WritePrescriptionScreen.route);

            },
            child: Text("Select",
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}