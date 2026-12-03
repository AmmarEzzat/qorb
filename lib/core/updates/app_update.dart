// lib/core/updates/app_update.dart
//
// تنبيه تحديث داخل التطبيق (لحد ما ننزل على Google Play).
//
// الفكرة: التطبيق بيقرا ملف version.json المنشور على موقعك، ويقارن النسخة
// اللي عليه بآخر نسخة. لو في نسخة أحدث بيظهر dialog فيه "ما الجديد" وزرار
// "تحديث الآن" بيفتح رابط الـ APK. ولو نسخة المستخدم أقدم من minSupportedVersion
// الـ dialog بيبقى إجباري (مايتقفلش).
//
// بيشتغل على أندرويد بس. على الويب الصفحة بتتحدث بإعادة التحميل، وعلى iOS
// مفيش APK. المكتبات المطلوبة (لو مش مضافة):
//   flutter pub add http package_info_plus url_launcher
//
// الاستخدام: لف الـ child جوه MaterialApp.builder بـ UpdateGate:
//   builder: (context, child) => UpdateGate(navigatorKey: navKey, child: child!),
//
// كل إصدار جديد:
//   1) ارفع الـ version في pubspec.yaml (مثلاً 1.0.1+2).
//   2) ابنِ الـ APK وارفعه على GitHub Releases باسم qorb.apk.
//   3) عدّل version.json (latestVersion وnotes) وانشره على الموقع.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shafy/utils/Colors.dart';

/// رابط ملف version.json على موقعك. TODO غيّره لدومينك الحقيقي.
const String kUpdateManifestUrl = 'https://qorb-landing.web.app/version.json';

// ───────────────────────── مقارنة النسخ ─────────────────────────
/// بيقارن "1.2.3" مع "1.10.0" رقم برقم (مش كنص). بيتجاهل +build و-suffix.
int compareVersions(String a, String b) {
  List<int> parse(String v) => v
      .split('+')
      .first
      .split('-')
      .first
      .split('.')
      .map((p) => int.tryParse(p.trim()) ?? 0)
      .toList();

  final x = parse(a);
  final y = parse(b);
  final len = x.length > y.length ? x.length : y.length;
  for (var i = 0; i < len; i++) {
    final xi = i < x.length ? x[i] : 0;
    final yi = i < y.length ? y[i] : 0;
    if (xi != yi) return xi.compareTo(yi);
  }
  return 0;
}

class AppUpdateInfo {
  final String currentVersion;
  final String latestVersion;
  final String minSupportedVersion;
  final String apkUrl;
  final List<String> notes;

  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.minSupportedVersion,
    required this.apkUrl,
    required this.notes,
  });

  bool get hasUpdate => compareVersions(latestVersion, currentVersion) > 0;

  /// نسخة المستخدم أقدم من أقل نسخة مدعومة: لازم يحدّث.
  bool get forced => compareVersions(currentVersion, minSupportedVersion) < 0;
}

class AppUpdateService {
  AppUpdateService._();

  /// بيرجّع null لو مش أندرويد، أو الرابط لسه مش متظبط، أو حصل أي فشل في الشبكة.
  /// الفشل بصمت عن قصد: ماينفعش تنبيه تحديث يعطّل التطبيق.
  static Future<AppUpdateInfo?> check() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      debugPrint('UPDATE: skipped (not Android; web/iOS/desktop are ignored)');
      return null;
    }
    if (kUpdateManifestUrl.contains('YOUR-')) {
      debugPrint('UPDATE: skipped, kUpdateManifestUrl is still the placeholder');
      return null;
    }

    try {
      // ?t= عشان الـ CDN والمتصفح مايرجّعوش نسخة قديمة من الملف
      final uri = Uri.parse(
          '$kUpdateManifestUrl?t=${DateTime.now().millisecondsSinceEpoch}');
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) {
        debugPrint('UPDATE: manifest HTTP ${res.statusCode} from $kUpdateManifestUrl');
        return null;
      }

      // bodyBytes + utf8 عشان الملاحظات العربي ماتبوظش
      final json = jsonDecode(utf8.decode(res.bodyBytes));
      if (json is! Map) {
        debugPrint('UPDATE: manifest is not a JSON object');
        return null;
      }
      final a = (json['android'] is Map ? json['android'] : json) as Map;

      final latest = (a['latestVersion'] ?? '').toString();
      final apk = (a['apkUrl'] ?? '').toString();
      if (latest.isEmpty || apk.isEmpty) {
        debugPrint('UPDATE: manifest missing latestVersion or apkUrl');
        return null;
      }

      final pkg = await PackageInfo.fromPlatform();
      final notes = (a['notes'] is List)
          ? (a['notes'] as List).map((e) => e.toString()).toList()
          : <String>[];

      final info = AppUpdateInfo(
        currentVersion: pkg.version,
        latestVersion: latest,
        minSupportedVersion:
        (a['minSupportedVersion'] ?? '0.0.0').toString(),
        apkUrl: apk,
        notes: notes,
      );
      debugPrint('UPDATE: installed=${info.currentVersion} '
          'latest=${info.latestVersion} min=${info.minSupportedVersion} '
          'hasUpdate=${info.hasUpdate} forced=${info.forced}');
      return info;
    } catch (e) {
      debugPrint('UPDATE CHECK skipped: $e');
      return null;
    }
  }
}

// ───────────────────────── Gate ─────────────────────────
/// لفّه حوالين الـ home. بيفحص عند فتح التطبيق وعند الرجوع من الخلفية
/// (مرة كل 30 دقيقة على الأكتر)، ويظهر الـ dialog لو في تحديث.
class UpdateGate extends StatefulWidget {
  final Widget child;
  final GlobalKey<NavigatorState>? navigatorKey;
  const UpdateGate({super.key, required this.child, this.navigatorKey});

  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> with WidgetsBindingObserver {
  static DateTime? _lastCheck;
  static bool _showing = false;
  static bool _checking = false;
  static const Duration _minGap = Duration(minutes: 30);
  static const Duration _snooze = Duration(hours: 24);
  bool _showingHere = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeCheck());
  }

  @override
  void dispose() {
    if (_showingHere) {
      _showing = false;
      _showingHere = false;
    }
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _maybeCheck();
  }

  Future<bool> _snoozed(String version) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final at = prefs.getInt('update_snooze_$version');
      if (at == null) return false;
      return DateTime.now()
          .difference(DateTime.fromMillisecondsSinceEpoch(at)) <
          _snooze;
    } catch (_) {
      return false;
    }
  }

  Future<void> _snooze24h(String version) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
          'update_snooze_$version', DateTime.now().millisecondsSinceEpoch);
    } catch (_) {}
  }

  Future<void> _maybeCheck() async {
    if (_showing || _checking) return;
    final now = DateTime.now();
    if (_lastCheck != null && now.difference(_lastCheck!) < _minGap) return;

    _checking = true;
    AppUpdateInfo? info;
    try {
      info = await AppUpdateService.check();
    } finally {
      _checking = false;
    }
    if (info == null) return; // السبب اتطبع جوه check(). ومابنسجّلش _lastCheck
    // عشان الفحص الفاشل (شبكة لسه ما جهزتش مثلاً) يتعاد عند أول فرصة.
    final updateInfo = info;
    if (!updateInfo.hasUpdate) {
      _lastCheck = now;
      debugPrint('UPDATE: no dialog, installed version is already the latest');
      return;
    }
    if (!mounted) return;
    if (!updateInfo.forced && await _snoozed(updateInfo.latestVersion)) {
      _lastCheck = now;
      debugPrint('UPDATE: no dialog, snoozed for 24h after "later" '
          '(clear the app data to reset)');
      return;
    }
    if (!mounted) return;

    final dialogContext = widget.navigatorKey != null
        ? widget.navigatorKey!.currentContext
        : context;
    if (dialogContext == null || !dialogContext.mounted) return;

    _lastCheck = now;
    _showing = true;
    _showingHere = true;
    _UpdateChoice? choice;
    try {
      choice = await showDialog<_UpdateChoice>(
        context: dialogContext,
        barrierDismissible: !updateInfo.forced,
        builder: (_) => PopScope(
          canPop: !updateInfo.forced,
          child: _UpdateDialog(info: updateInfo),
        ),
      );
    } finally {
      if (_showingHere) {
        _showing = false;
        _showingHere = false;
      }
    }

    if (choice == _UpdateChoice.later) {
      await _snooze24h(updateInfo.latestVersion);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

enum _UpdateChoice { later }

// ───────────────────────── Dialog ─────────────────────────
class _UpdateDialog extends StatelessWidget {
  final AppUpdateInfo info;
  const _UpdateDialog({required this.info});

  Future<void> _openApk() async {
    final uri = Uri.tryParse(info.apkUrl);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('UPDATE open url failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        title: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.blueColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.system_update_alt_rounded,
                  color: AppColors.blueColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                info.forced ? 'تحديث مطلوب' : 'إصدار جديد من قرب',
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 18),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                info.forced
                    ? 'النسخة اللي معاك (${info.currentVersion}) لم تعد مدعومة. '
                    'حدّث لنسخة ${info.latestVersion} عشان تكمّل.'
                    : 'متاح الآن الإصدار ${info.latestVersion} '
                    '(معاك ${info.currentVersion}).',
                style: TextStyle(
                    color: Colors.grey.shade700, fontSize: 13.5, height: 1.6),
              ),
              if (info.notes.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text('الجديد في هذا الإصدار',
                    style:
                    TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                const SizedBox(height: 6),
                for (final n in info.notes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 7, left: 8),
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: AppColors.greenColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(n,
                              style: const TextStyle(
                                  fontSize: 13.5, height: 1.6)),
                        ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 10),
              Text(
                'هيتنزل ملف التثبيت من المتصفح، افتحه وأكمل التثبيت. '
                    'بياناتك وحسابك هيفضلوا زي ما هم.',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
              ),
            ],
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        actions: [
          if (!info.forced)
            TextButton(
              onPressed: () => Navigator.pop(context, _UpdateChoice.later),
              child: Text('لاحقاً',
                  style: TextStyle(color: Colors.grey.shade600)),
            ),
          ElevatedButton.icon(
            onPressed: _openApk,
            icon: const Icon(Icons.download_rounded,
                size: 18, color: Colors.white),
            label: const Text('تحديث الآن',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w800)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.greenColor,
              elevation: 0,
              padding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      ),
    );
  }
}