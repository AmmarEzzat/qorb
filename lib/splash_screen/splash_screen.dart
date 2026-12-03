import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shafy/app/home_decider.dart';
import 'package:shafy/features/auth/login/login_screen.dart';
import 'package:shafy/utils/Colors.dart';

/// Splash معناها "قرب": نقطتين (المريض والدكتور) بيقرّبوا من بعض، يتقابلوا في
/// نص الشاشة، وتطلع من اللقاء موجة، وبعدها اللوجو والاسم والعبارة.
///
/// وضعين:
///  • navigateAfter = false (الافتراضي): بتتعرض كـ home في main.dart (قبل ما الـ
///    providers والـ routes يتبنوا). مابتنتقلش لأي شاشة، و MyApp هو اللي بيبدّلها
///    بعد SplashScreen.totalDuration. أي Navigator.push لـ HomeDecider هنا
///    بيطلّع ProviderNotFoundException.
///  • navigateAfter = true: بتتفتح كـ route (SplashScreen.route) جوه التطبيق
///    الأساسي، فبتعمل إعادة توجيه بعد لحظة: HomeDecider لو في مستخدم، وإلا شاشة
///    الدخول. ده اللي بتحتاجه أي شاشة بتنادي pushNamed(SplashScreen.route)
///    (زي بعد إكمال الملف الشخصي).
///
/// ملحوظة: ماتحطش letterSpacing على أي نص عربي هنا، لأنه بيفكّ اتصال الحروف.
class SplashScreen extends StatefulWidget {
  static const String route = "SplashScreen";

  /// مدة الأنيميشن نفسها.
  static const Duration animationDuration = Duration(milliseconds: 3200);

  /// أقل مدة تفضل فيها الـ Splash ظاهرة قبل ما MyApp يبدّلها (الأنيميشن + وقفة).
  static const Duration totalDuration = Duration(milliseconds: 3600);

  /// شوف الشرح فوق.
  final bool navigateAfter;

  const SplashScreen({super.key, this.navigateAfter = false});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  late final Animation<double> _approach; // النقطتين بتقرّب
  late final Animation<double> _logoIn; // اللوجو بيظهر مكان اللقاء
  late final Animation<double> _ripple; // الموجة
  late final Animation<double> _wordIn; // الاسم
  late final Animation<double> _tagIn; // العبارة

  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'SplashScreen',
      screenClass: 'SplashScreen',
    );

    _c = AnimationController(
      vsync: this,
      duration: SplashScreen.animationDuration,
    );

    Animation<double> phase(double from, double to, Curve curve) =>
        CurvedAnimation(parent: _c, curve: Interval(from, to, curve: curve));

    _approach = phase(0.00, 0.38, Curves.easeInOutCubic);
    _logoIn = phase(0.34, 0.56, Curves.easeOutBack);
    _ripple = phase(0.34, 0.78, Curves.easeOut);
    _wordIn = phase(0.50, 0.74, Curves.easeOutCubic);
    _tagIn = phase(0.68, 0.92, Curves.easeOut);

    // بتشتغل مرة وتثبت على آخر فريم (لحد ما MyApp يبدّلها، أو لحد إعادة التوجيه).
    _c.forward();

    if (widget.navigateAfter) {
      Future<void>.delayed(const Duration(milliseconds: 1000), _goNext);
    }
  }

  /// بتتنفذ في وضع navigateAfter بس.
  void _goNext() {
    if (!mounted || _navigated) return;
    _navigated = true;

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => HomeDecider(uid: user.uid)),
            (route) => false,
      );
    } else {
      Navigator.pushNamedAndRemoveUntil(
        context,
        LoginScreen.route,
            (route) => false,
      );
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // ───────────────────────── Pieces ─────────────────────────
  Widget _dot(Color color, double dx, double opacity) {
    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(dx, 0),
        child: Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.6),
                blurRadius: 14,
                spreadRadius: 1,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ring({required double progress, required Color color}) {
    if (progress <= 0 || progress >= 1) return const SizedBox.shrink();
    final size = 96 + progress * 190;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: color.withValues(alpha: (1 - progress) * 0.6),
          width: 2,
        ),
      ),
    );
  }

  Widget _logo() {
    return Container(
      width: 96,
      height: 96,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Image.asset(
        'assets/images/qorb icon.png',
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Icon(
          Icons.health_and_safety_rounded,
          size: 48,
          color: AppColors.blueColor,
        ),
      ),
    );
  }

  // ───────────────────────── Build ─────────────────────────
  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final tagline = isAr ? 'صحتك.. أقرب إليك' : 'Your care, closer to you';
    final deepBlue = Color.lerp(AppColors.blueColor, Colors.black, 0.28)!;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.blueColor, deepBlue],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final gap =
                    14.0 + (width * 0.34 - 14.0) * (1 - _approach.value);
                final dotsOpacity = (1 - _logoIn.value).clamp(0.0, 1.0);
                final logoOpacity = _logoIn.value.clamp(0.0, 1.0);
                final logoScale = 0.55 + 0.45 * _logoIn.value;

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ━━━ المشهد: نقطتين بيقرّبوا ثم لوجو وموجة ━━━
                    SizedBox(
                      height: 300,
                      width: double.infinity,
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          _ring(progress: _ripple.value, color: Colors.white),
                          _ring(
                            progress: ((_ripple.value - 0.2) / 0.8)
                                .clamp(0.0, 1.0),
                            color: AppColors.greenColor,
                          ),
                          _dot(AppColors.greenColor, -gap, dotsOpacity),
                          _dot(Colors.white, gap, dotsOpacity),
                          Opacity(
                            opacity: logoOpacity,
                            child: Transform.scale(
                              scale: logoScale,
                              child: _logo(),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ━━━ الاسم ━━━
                    Opacity(
                      opacity: _wordIn.value.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, 16 * (1 - _wordIn.value)),
                        child: Column(
                          children: [
                            const Text(
                              'قرب',
                              style: TextStyle(
                                fontSize: 54,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'QORB',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.75),
                                letterSpacing: 14 - 6 * _wordIn.value,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              width: 44 * _wordIn.value.clamp(0.0, 1.0),
                              height: 3,
                              decoration: BoxDecoration(
                                color: AppColors.greenColor,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // ━━━ العبارة ━━━
                    Opacity(
                      opacity: _tagIn.value.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, 10 * (1 - _tagIn.value)),
                        child: Text(
                          tagline,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.92),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}