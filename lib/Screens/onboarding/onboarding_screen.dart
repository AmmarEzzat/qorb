import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/auth/login/login_screen.dart';
import '../../utils/Colors.dart';
import '../../utils/locale_provider.dart';

class OnboardingScreen extends StatefulWidget {
  static const String route = "OnboardingScreen";
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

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
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_done', true);
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, LoginScreen.route, (r) => false);
  }

  void _next(int lastIndex) {
    if (_page < lastIndex) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeInOut,
      );
    } else {
      _finish();
    }
  }

  List<_Slide> _slides(AppLocalizations l10n) => [
    _Slide(
      icon: Icons.health_and_safety_rounded,
      title: l10n.onboarding1Title,
      description: l10n.onboarding1Desc,
      color: AppColors.blueColor,
      tags: [l10n.onboarding1Tag1, l10n.onboarding1Tag2, l10n.onboarding1Tag3],
    ),
    _Slide(
      icon: Icons.event_available_rounded,
      title: l10n.onboarding2Title,
      description: l10n.onboarding2Desc,
      color: const Color(0xFF10B981),
      tags: [l10n.onboarding2Tag1, l10n.onboarding2Tag2, l10n.onboarding2Tag3],
    ),
    _Slide(
      icon: Icons.medication_rounded,
      title: l10n.onboarding3Title,
      description: l10n.onboarding3Desc,
      color: const Color(0xFF8B5CF6),
      tags: [l10n.onboarding3Tag1, l10n.onboarding3Tag2, l10n.onboarding3Tag3],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final slides = _slides(l10n);
    final active = slides[_page];
    final isLast = _page == slides.length - 1;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      body: SafeArea(
        child: Column(
          children: [
            // ━━━ الشريط العلوي ━━━
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const _LanguageToggle(),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: isLast ? 0 : 1,
                    child: TextButton(
                      onPressed: isLast ? null : _finish,
                      child: Text(
                        l10n.skip,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ━━━ الكارت ━━━
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: _card(l10n, slides, active, isLast),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(
      AppLocalizations l10n,
      List<_Slide> slides,
      _Slide active,
      bool isLast,
      ) {
    return LayoutBuilder(
      builder: (context, box) {
        // شاشة قصيرة: نخلي المحتوى يتسكرول بدل ما يحصل overflow
        final compact = box.maxHeight < 600;

        final pager = PageView.builder(
          controller: _controller,
          onPageChanged: (i) => setState(() => _page = i),
          itemCount: slides.length,
          itemBuilder: (_, i) => _SlideView(slide: slides[i]),
        );

        final body = Column(
          mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
          children: [
            const SizedBox(height: 18),
            _BrandHeader(l10n: l10n, color: active.color, compact: compact),
            const SizedBox(height: 8),
            if (compact) SizedBox(height: 300, child: pager) else Expanded(child: pager),
            _Dots(count: slides.length, index: _page, color: active.color),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: active.color,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () => _next(slides.length - 1),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            isLast ? l10n.startNow : l10n.next,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 8),
                          // الأيقونة دي بتتعكس لوحدها في RTL، فمش محتاجين شرط لغة
                          const Icon(Icons.arrow_forward_rounded, size: 20),
                        ],
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _finish,
                    child: Text(
                      l10n.login,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        );

        return AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: active.color.withValues(alpha: 0.10),
                blurRadius: 30,
                spreadRadius: 2,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: compact
                ? SingleChildScrollView(
                physics: const BouncingScrollPhysics(), child: body)
                : body,
          ),
        );
      },
    );
  }
}

// ───────────────────────── أجزاء الشاشة ─────────────────────────

class _BrandHeader extends StatelessWidget {
  final AppLocalizations l10n;
  final Color color;
  final bool compact;
  const _BrandHeader(
      {required this.l10n, required this.color, required this.compact});

  @override
  Widget build(BuildContext context) {
    final size = compact ? 64.0 : 76.0;
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: size,
          height: size,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: color.withValues(alpha: 0.2), width: 1.5),
          ),
          child: Image.asset(
            'assets/images/qorb icon.png',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Icon(
              Icons.health_and_safety_rounded,
              size: 36,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          l10n.appName,
          style: TextStyle(
            fontSize: compact ? 24 : 28,
            fontWeight: FontWeight.w800,
            color: AppColors.blackColor,
            letterSpacing: 0.5,
          ),
        ),
        if (!compact) ...[
          const SizedBox(height: 6),
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withValues(alpha: 0.25)),
            ),
            child: Text(
              l10n.onboardingTagline,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SlideView extends StatelessWidget {
  final _Slide slide;
  const _SlideView({required this.slide});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 240),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: slide.color.withValues(alpha: 0.1),
                ),
                child: Icon(slide.icon, size: 42, color: slide.color),
              ),
              const SizedBox(height: 16),
              Text(
                slide.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                slide.description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: Colors.grey.shade600,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tag in slide.tags)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: slide.color.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: slide.color.withValues(alpha: 0.15)),
                      ),
                      child: Text(
                        tag,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: slide.color,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  final int count;
  final int index;
  final Color color;
  const _Dots({required this.count, required this.index, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: index == i ? 28 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: index == i ? color : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
      ],
    );
  }
}

class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LocaleProvider>();
    final isAr = provider.isArabic;

    return InkWell(
      onTap: provider.toggleLocale,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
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
            Text(isAr ? "🇬🇧" : "🇪🇬", style: const TextStyle(fontSize: 16)),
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

class _Slide {
  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final List<String> tags;

  const _Slide({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.tags,
  });
}