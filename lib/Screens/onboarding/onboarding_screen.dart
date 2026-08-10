import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/auth/login/login_screen.dart';
import '../../utils/Colors.dart';
import '../../utils/app_sizes.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_spacing.dart';
import '../../utils/locale_provider.dart';
import '../../widget/language_toggle.dart';

class OnboardingScreen extends StatefulWidget {
  static const String route = "OnboardingScreen";
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  List<_OnboardingData> _getPages(AppLocalizations l10n) => [
    _OnboardingData(
      icon: Icons.medical_services_outlined,
      color: AppColors.blueColor,
      title: l10n.onboarding1Title,
      description: l10n.onboarding1Desc,
    ),
    _OnboardingData(
      icon: Icons.description_outlined,
      color: AppColors.greenColor,
      title: l10n.onboarding2Title,
      description: l10n.onboarding2Desc,
    ),
    _OnboardingData(
      icon: Icons.people_outline,
      color: Colors.purple,
      title: l10n.onboarding3Title,
      description: l10n.onboarding3Desc,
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
    final l10n = AppLocalizations.of(context)!;
    final pages = _getPages(l10n);
    final isAr = context.watch<LocaleProvider>().isArabic;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // ━━━ Top Bar ━━━
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSizes.spaceLG,
                vertical: AppSizes.spaceMD,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // ← Language Toggle
                  _LanguageToggleButton(),

                  // ← Skip Button
                  TextButton(
                    onPressed: _finishOnboarding,
                    child: Text(
                        l10n.skip,
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: AppSizes.md,
                        )),
                  ),
                ],
              ),
            ),

            // ━━━ Pages ━━━
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (i) =>
                    setState(() => _currentPage = i),
                itemCount: pages.length,
                itemBuilder: (_, i) =>
                    _buildPage(pages[i]),
              ),
            ),

            // ━━━ Bottom ━━━
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSizes.spaceXX,
                0,
                AppSizes.spaceXX,
                AppSizes.spaceXX,
              ),
              child: Column(
                children: [
                  // Dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(pages.length, (i) =>
                        AnimatedContainer(
                          duration: Duration(milliseconds: 300),
                          margin: EdgeInsets.symmetric(
                              horizontal: AppSizes.spaceXS),
                          width: _currentPage == i
                              ? AppSizes.spaceXX : AppSizes.spaceSM,
                          height: AppSizes.spaceSM,
                          decoration: BoxDecoration(
                            color: _currentPage == i
                                ? pages[_currentPage].color
                                : Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(
                                AppSizes.spaceXS),
                          ),
                        )),
                  ),

                  AppSpacing.hXX,

                  // Button
                  SizedBox(
                    width: double.infinity,
                    height: AppSizes.btnLG,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                        pages[_currentPage].color,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                                AppSizes.radiusLG)),
                        elevation: 0,
                      ),
                      onPressed: () {
                        if (_currentPage < pages.length - 1) {
                          _pageController.nextPage(
                            duration: Duration(
                                milliseconds: 400),
                            curve: Curves.easeInOut,
                          );
                        } else {
                          _finishOnboarding();
                        }
                      },
                      child: Text(
                          _currentPage < pages.length - 1
                              ? l10n.next
                              : l10n.startNow,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: AppSizes.lg,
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

  Widget _buildPage(_OnboardingData data) {
    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal: AppSizes.spaceXXL),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icon Circle
          Container(
            width: AppSizes.w(55),
            height: AppSizes.w(55),
            decoration: BoxDecoration(
              color: data.color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              data.icon,
              size: AppSizes.w(25),
              color: data.color,
            ),
          ),

          AppSpacing.hXXL,

          Text(
            data.title,
            style: AppTextStyles.h1.copyWith(
                color: data.color),
            textAlign: TextAlign.center,
          ),

          AppSpacing.hMD,

          Text(
            data.description,
            style: AppTextStyles.bodyLG.copyWith(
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

// ━━━ Language Toggle Button ━━━
class _LanguageToggleButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LocaleProvider>();
    final isAr = provider.isArabic;

    return GestureDetector(
      onTap: () => provider.toggleLocale(),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppSizes.spaceMD,
          vertical: AppSizes.spaceXS,
        ),
        decoration: BoxDecoration(
          color: AppColors.blueColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(
              AppSizes.radiusXXL),
          border: Border.all(
              color: AppColors.blueColor.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
                isAr ? "🇬🇧" : "🇪🇬",
                style: TextStyle(fontSize: AppSizes.lg)),
            SizedBox(width: AppSizes.spaceXS),
            Text(
                isAr ? "EN" : "عربي",
                style: TextStyle(
                  color: AppColors.blueColor,
                  fontSize: AppSizes.sm,
                  fontWeight: FontWeight.bold,
                )),
          ],
        ),
      ),
    );
  }
}

// ━━━ Data Model ━━━
class _OnboardingData {
  final IconData icon;
  final Color color;
  final String title;
  final String description;

  _OnboardingData({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
  });
}