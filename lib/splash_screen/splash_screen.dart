import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shafy/app/home_decider.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'dart:async';

import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import '../../../utils/Colors.dart';

import '../features/auth/login/login_screen.dart';


class SplashScreen extends StatefulWidget {

  static const String route = "SplashScreen";
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {

  late AnimationController _controller;
  late Animation<double> _sizeAnimation;
  late Animation<double> _positionAnimation;


  late AnimationController _iconController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _rotationAnimation;

  // منطق كتابة النص (Typewriter effect)
  final String fullText = "Your Health, Our Priority";
  String displayedText = "";
  int _currentIndex = 0;
  bool _startTyping = false;
  bool _showNewImage = false;
  Timer? _typingTimer;

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'SplashScreen',
      screenClass: 'SplashScreen',
    );

    // 1. تعريف الكنترولر الأول (اللوجو)
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..forward().whenComplete(() {
      setState(() {
        _startTyping = true;
      });
      _startTypingEffect();
    });

    // أنيميشن تغيير الحجم (TweenSequence)
    _sizeAnimation = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 50.0, end: 100.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 100.0, end: 150.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 150.0, end: 120.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    // أنيميشن النزول من فوق
    _positionAnimation = Tween<double>(begin: -200.0, end: 0.0)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    // 2. تعريف الكنترولر الثاني (للأيقونات الإضافية لو موجودة)
    _iconController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(2.0, 2.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _iconController, curve: Curves.easeOut));

    _rotationAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _iconController, curve: Curves.easeOut));
  }

  void _startTypingEffect() {
    _typingTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (_currentIndex < fullText.length) {
        setState(() {
          displayedText += fullText[_currentIndex];
          _currentIndex++;
        });
      } else {
        timer.cancel();
        _iconController.forward();
        setState(() {
          _showNewImage = true;
        });

        // التوجيه الفوري والحي للشاشة المناسبة بعد اكتمال الأنيميشن
        Timer(const Duration(milliseconds: 1200), () {
          if (!mounted) return;
          final user = FirebaseAuth.instance.currentUser;
          if (user != null) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => HomeDecider(uid: user.uid),
              ),
            );
          } else {
            Navigator.pushReplacementNamed(context, LoginScreen.route);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _iconController.dispose();
    _typingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.blueColor,
      body: SafeArea(
        child: Center(
          child: AnimatedBuilder(
            animation: Listenable.merge([_controller, _iconController]),
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, _positionAnimation.value),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        // اللوجو الأساسي

                       Text(
                          'qorb',
                       style: AppStyles.w800white.copyWith(fontSize: 40),


                        ),
                        

                      ],
                    ),
                    const SizedBox(height: 10),

                    AppSpacing.hXL,
                    // النص اللي بيتكتب حرف حرف
                    if (_startTyping)
                      Text(
                        displayedText,
                        style: TextStyle(
                          fontSize: AppSizes.xl,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 1.2,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
