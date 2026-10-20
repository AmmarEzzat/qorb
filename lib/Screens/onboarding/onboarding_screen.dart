import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/auth/login/login_screen.dart';
import '../../utils/Colors.dart';
import '../../utils/app_sizes.dart';
import '../../utils/locale_provider.dart';

class OnboardingScreen extends StatefulWidget {
  static const String route = "OnboardingScreen";
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'OnboardingScreen',
      screenClass: 'OnboardingScreen',
    );
  }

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
        context,
        LoginScreen.route,
        (r) => false,
      );
    }
  }

  List<_OnboardingSlideData> _getPages(AppLocalizations l10n) => [
        _OnboardingSlideData(
          title: l10n.onboarding1Title,
          description: l10n.onboarding1Desc,
          accentColor: AppColors.blueColor,
          tags: [
            l10n.onboarding1Tag1,
            l10n.onboarding1Tag2,
            l10n.onboarding1Tag3,
          ],
        ),
        _OnboardingSlideData(
          title: l10n.onboarding2Title,
          description: l10n.onboarding2Desc,
          accentColor: const Color(0xFF10B981), // Emerald Green
          tags: [
            l10n.onboarding2Tag1,
            l10n.onboarding2Tag2,
            l10n.onboarding2Tag3,
          ],
        ),
        _OnboardingSlideData(
          title: l10n.onboarding3Title,
          description: l10n.onboarding3Desc,
          accentColor: const Color(0xFF8B5CF6), // Royal Purple
          tags: [
            l10n.onboarding3Tag1,
            l10n.onboarding3Tag2,
            l10n.onboarding3Tag3,
          ],
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final slides = _getPages(l10n);
    final isArabic = context.watch<LocaleProvider>().isArabic;
    final activeSlide = slides[_currentPage];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      body: SafeArea(
        child: Column(
          children: [
            // ━━━ Top Header Bar ━━━
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSizes.spaceLG,
                vertical: AppSizes.spaceSM,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // ← Language Toggle Pill
                  const _LanguageToggleButton(),

                  // ← Skip Text Button
                  TextButton(
                    onPressed: _finishOnboarding,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.grey.shade700,
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSizes.spaceMD,
                        vertical: AppSizes.spaceXS,
                      ),
                    ),
                    child: Text(
                      l10n.skip,
                      style: TextStyle(
                        fontSize: AppSizes.md,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ━━━ Center Framed Card Container ━━━
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSizes.spaceLG,
                  AppSizes.spaceXS,
                  AppSizes.spaceLG,
                  AppSizes.spaceMD,
                ),
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 420),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: const Color(0xFFE2E8F0),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: activeSlide.accentColor.withValues(alpha: 0.08),
                          blurRadius: 30,
                          spreadRadius: 2,
                          offset: const Offset(0, 10),
                        ),
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 15,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: 16),

                          // ━━━ App Branding Header Inside Card ━━━
                          _buildBrandHeader(l10n, activeSlide),

                          const SizedBox(height: 16),

                          // ━━━ Slide Content Carousel ━━━
                          SizedBox(
                            height: 280,
                            child: PageView.builder(
                              controller: _pageController,
                              onPageChanged: (i) =>
                                  setState(() => _currentPage = i),
                              itemCount: slides.length,
                              itemBuilder: (_, index) {
                                final slide = slides[index];
                                return _buildSlideContent(slide);
                              },
                            ),
                          ),

                          const SizedBox(height: 12),

                          // ━━━ Dot Indicator ━━━
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              slides.length,
                              (i) => AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                                margin: const EdgeInsets.symmetric(
                                    horizontal: 4),
                                width: _currentPage == i ? 28 : 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: _currentPage == i
                                      ? activeSlide.accentColor
                                      : Colors.grey.shade300,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),

                          // ━━━ Action Buttons Area ━━━
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24),
                            child: Column(
                              children: [
                                // Primary Button ("التالي" / "ابدأ الآن")
                                SizedBox(
                                  width: double.infinity,
                                  height: 52,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: activeSlide.accentColor,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(16),
                                      ),
                                    ),
                                    onPressed: () {
                                      if (_currentPage < slides.length - 1) {
                                        _pageController.nextPage(
                                          duration: const Duration(
                                              milliseconds: 400),
                                          curve: Curves.easeInOut,
                                        );
                                      } else {
                                        _finishOnboarding();
                                      }
                                    },
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          _currentPage < slides.length - 1
                                              ? l10n.next
                                              : l10n.startNow,
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Icon(
                                          isArabic
                                              ? Icons.arrow_back_rounded
                                              : Icons.arrow_forward_rounded,
                                          size: 20,
                                          color: Colors.white,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 8),

                                // Secondary Link (Sign In)
                                TextButton(
                                  onPressed: _finishOnboarding,
                                  child: Text(
                                    l10n.login,
                                    style: TextStyle(
                                      color: Colors.grey.shade700,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 12),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            )],
        ),
      ),
    );
  }

  Widget _buildBrandHeader(AppLocalizations l10n, _OnboardingSlideData activeSlide) {
    return Column(
      children: [
        // App Icon inside elegant framed box
        Container(
          width: 80,
          height: 80,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: activeSlide.accentColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: activeSlide.accentColor.withValues(alpha: 0.2),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: activeSlide.accentColor.withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Image.asset(
            'assets/images/qorb icon.png',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => Icon(
              Icons.health_and_safety_rounded,
              size: 40,
              color: activeSlide.accentColor,
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Brand Name Text
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.appName,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppColors.blackColor,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),

        const SizedBox(height: 6),

        // Tagline Pill Badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: activeSlide.accentColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: activeSlide.accentColor.withValues(alpha: 0.25),
              width: 1,
            ),
          ),
          child: Text(
            l10n.onboardingTagline,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: activeSlide.accentColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSlideContent(_OnboardingSlideData slide) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Slide Headline
          Text(
            slide.title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E293B),
              height: 1.3,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 10),

          // Slide Description
          Text(
            slide.description,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w400,
              color: Colors.grey.shade600,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 16),

          // Feature Badges Chips
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: slide.tags.map((tag) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: slide.accentColor.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: slide.accentColor.withValues(alpha: 0.15),
                  ),
                ),
                child: Text(
                  tag,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: slide.accentColor,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ━━━ Language Toggle Button Component ━━━
class _LanguageToggleButton extends StatelessWidget {
  const _LanguageToggleButton();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LocaleProvider>();
    final isAr = provider.isArabic;

    return InkWell(
      onTap: () => provider.toggleLocale(),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isAr ? "🇬🇧" : "🇪🇬",
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(width: 6),
            Text(
              isAr ? "EN" : "عربي",
              style: TextStyle(
                color: AppColors.blueColor,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ━━━ Data Model ━━━
class _OnboardingSlideData {
  final String title;
  final String description;
  final Color accentColor;
  final List<String> tags;

  _OnboardingSlideData({
    required this.title,
    required this.description,
    required this.accentColor,
    required this.tags,
  });
}
