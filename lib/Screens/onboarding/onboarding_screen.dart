// lib/Screens/onboarding/onboarding_screen.dart

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/auth/login/login_screen.dart';
import '../../utils/Colors.dart';

class OnboardingScreen extends StatefulWidget {
  static const String route = "OnboardingScreen";
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingData> _pages = [
    OnboardingData(
      icon: Icons.medical_services_outlined,
      color: Color(0xFF1565C0),
      title: "ابحث عن طبيبك بسهولة",
      titleEn: "Find Your Doctor Easily",
      description:
      "ابحث بين عشرات الأطباء المتخصصين،\n"
          "شوف مواعيدهم وأسعارهم، واحجز في ثواني.",
    ),
    OnboardingData(
      icon: Icons.description_outlined,
      color: Color(0xFF2E7D32),
      title: "روشتات رقمية آمنة",
      titleEn: "Safe Digital Prescriptions",
      description:
      "الدكتور بيبعتلك الروشتة على موبايلك مباشرة،\n"
          "وبتتحفظ في سجلك الطبي للأبد.",
    ),
    OnboardingData(
      icon: Icons.people_outline,
      color: Color(0xFF6A1B9A),
      title: "اهتم بصحة أسرتك كلها",
      titleEn: "Care for Your Whole Family",
      description:
      "أضف أفراد أسرتك واحجز لهم مواعيد،\n"
          "وتابع سجلاتهم الطبية في مكان واحد.",
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_done', true);
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(
          context, LoginScreen.route, (r) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Skip Button
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: TextButton(
                  onPressed: _finishOnboarding,
                  child: Text("تخطي",
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 14,
                      )),
                ),
              ),
            ),

            // Pages
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (i) =>
                    setState(() => _currentPage = i),
                itemCount: _pages.length,
                itemBuilder: (_, i) =>
                    _buildPage(_pages[i], height, width),
              ),
            ),

            // Dots + Button
            Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 32),
              child: Column(
                children: [
                  // Dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_pages.length, (i) =>
                        AnimatedContainer(
                          duration: Duration(milliseconds: 300),
                          margin: EdgeInsets.symmetric(horizontal: 4),
                          width: _currentPage == i ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _currentPage == i
                                ? _pages[_currentPage].color
                                : Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        )),
                  ),

                  SizedBox(height: 32),

                  // Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                        _pages[_currentPage].color,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      onPressed: () {
                        if (_currentPage < _pages.length - 1) {
                          _pageController.nextPage(
                            duration: Duration(milliseconds: 400),
                            curve: Curves.easeInOut,
                          );
                        } else {
                          _finishOnboarding();
                        }
                      },
                      child: Text(
                          _currentPage < _pages.length - 1
                              ? "التالي"
                              : "ابدأ الآن",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          )),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage(
      OnboardingData data, double height, double width) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icon Circle
          Container(
            width: width * 0.5,
            height: width * 0.5,
            decoration: BoxDecoration(
              color: data.color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              data.icon,
              size: width * 0.25,
              color: data.color,
            ),
          ),

          SizedBox(height: height * 0.06),

          Text(
            data.title,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: 8),

          Text(
            data.titleEn,
            style: TextStyle(
              fontSize: 14,
              color: data.color,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: height * 0.03),

          Text(
            data.description,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
              height: 1.8,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class OnboardingData {
  final IconData icon;
  final Color color;
  final String title;
  final String titleEn;
  final String description;

  OnboardingData({
    required this.icon,
    required this.color,
    required this.title,
    required this.titleEn,
    required this.description,
  });
}