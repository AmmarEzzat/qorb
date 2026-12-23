import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/dialog_utils.dart';

import '../../view_model/auth_cubit.dart';
import '../../view_model/auth_state.dart';
import '../widgets/auth_ui.dart';

class BuildLoginButton extends StatefulWidget {
  final TextEditingController emailController;
  final TextEditingController passwordController;

  const BuildLoginButton({
    super.key,
    required this.emailController,
    required this.passwordController,
  });

  @override
  State<BuildLoginButton> createState() => _BuildLoginButtonState();
}

class _BuildLoginButtonState extends State<BuildLoginButton> {
  static const int _maxAttempts = 5;
  static const int _lockSeconds = 60;
  static const String _attemptsKey = 'login_failed_attempts';
  static const String _lockUntilKey = 'login_lock_until_ms';

  int _failedAttempts = 0;
  int _remainingSeconds = 0;
  Timer? _lockTimer;

  bool get _isLocked => _remainingSeconds > 0;

  @override
  void initState() {
    super.initState();
    _restoreLockState();
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    super.dispose();
  }

  Future<void> _restoreLockState() async {
    final prefs = await SharedPreferences.getInstance();
    final attempts = prefs.getInt(_attemptsKey) ?? 0;
    final lockUntilMs = prefs.getInt(_lockUntilKey) ?? 0;
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    if (!mounted) return;

    if (lockUntilMs > nowMs) {
      final secs = ((lockUntilMs - nowMs) / 1000).ceil();
      setState(() {
        _failedAttempts = attempts;
        _remainingSeconds = secs;
      });
      _startCountdown();
    } else if (lockUntilMs > 0) {
      await _clearLockState();
    } else {
      setState(() => _failedAttempts = attempts);
    }
  }

  void _startCountdown() {
    _lockTimer?.cancel();
    _lockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds > 1) {
        setState(() => _remainingSeconds--);
      } else {
        timer.cancel();
        _clearLockState();
      }
    });
  }

  Future<void> _clearLockState() async {
    _lockTimer?.cancel();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_attemptsKey);
    await prefs.remove(_lockUntilKey);
    if (mounted) {
      setState(() {
        _failedAttempts = 0;
        _remainingSeconds = 0;
      });
    }
  }

  Future<void> _recordFailedAttempt({bool forceLock = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final nextAttempts = forceLock ? _maxAttempts : _failedAttempts + 1;

    if (nextAttempts >= _maxAttempts) {
      final lockUntil = DateTime.now()
          .add(const Duration(seconds: _lockSeconds))
          .millisecondsSinceEpoch;
      await prefs.setInt(_attemptsKey, nextAttempts);
      await prefs.setInt(_lockUntilKey, lockUntil);
      if (mounted) {
        setState(() {
          _failedAttempts = nextAttempts;
          _remainingSeconds = _lockSeconds;
        });
        _startCountdown();
      }
    } else {
      await prefs.setInt(_attemptsKey, nextAttempts);
      if (mounted) {
        setState(() => _failedAttempts = nextAttempts);
      }
    }
  }

  String _formatCountdown(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return BlocListener<AuthCubit, AuthState>(
      listener: (context, state) async {
        if (state is AuthSuccess) {
          await _clearLockState();
          return;
        }
        if (state is AuthError) {
          final isTooMany = state.message.contains('تجاوز عدد المحاولات');
          final isNetworkError = state.message.contains('اتصال الإنترنت');

          if (!isNetworkError) {
            await _recordFailedAttempt(forceLock: isTooMany);
          }

          if (!context.mounted) return;
          final errorMsg = _isLocked
              ? (isAr
                  ? 'تم إدخال بيانات غير صحيحة $_maxAttempts مرات. تم إيقاف تسجيل الدخول مؤقتاً لمدة $_lockSeconds ثانية لحماية حسابك. 🔒'
                  : 'Too many failed login attempts ($_maxAttempts). Login is temporarily locked for $_lockSeconds seconds. 🔒')
              : state.message;

          DialogUtils.showErrorDialog(
            context: context,
            error: errorMsg,
            title: l10n.alert,
          );
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_isLocked) ...[
            _StatusBanner(
              color: AppColors.redColor,
              icon: Icons.lock_clock_rounded,
              text: isAr
                  ? 'تم إيقاف تسجيل الدخول مؤقتاً لتكرار المحاولات الخاطئة. يمكنك المحاولة بعد $_remainingSeconds ثانية.'
                  : 'Too many failed attempts. Please wait $_remainingSeconds seconds before trying again.',
            ),
            const SizedBox(height: 12),
          ] else if (_failedAttempts >= 3) ...[
            _StatusBanner(
              color: Colors.amber.shade800,
              icon: Icons.warning_amber_rounded,
              text: isAr
                  ? 'تنبيه: متبقي ${_maxAttempts - _failedAttempts} محاولات قبل الإيقاف المؤقت.'
                  : 'Warning: ${_maxAttempts - _failedAttempts} attempts remaining before temporary lock.',
            ),
            const SizedBox(height: 12),
          ],
          AuthPrimaryButton(
            text: _isLocked
                ? (isAr
                    ? 'حاول بعد ${_formatCountdown(_remainingSeconds)}'
                    : 'Retry in ${_formatCountdown(_remainingSeconds)}')
                : l10n.login,
            icon: _isLocked ? Icons.lock_outline_rounded : Icons.login_rounded,
            enabled: !_isLocked,
            onPressed: () async {
              if (_isLocked) return;

              if (widget.emailController.text.trim().isEmpty ||
                  widget.passwordController.text.trim().isEmpty) {
                DialogUtils.showErrorDialog(
                  context: context,
                  error:
                      "من فضلك ادخل البريد الإلكتروني وكلمة المرور لإتمام الدخول. 🔑",
                  title: l10n.alert,
                );
                return;
              }

              DialogUtils.showLoading(
                context: context,
                message: l10n.loggingin,
              );

              try {
                await context.read<AuthCubit>().login(
                      widget.emailController.text.trim(),
                      widget.passwordController.text.trim(),
                    );
              } finally {
                if (context.mounted) {
                  DialogUtils.hideLoading(context);
                }
              }
            },
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String text;

  const _StatusBanner({
    required this.color,
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
