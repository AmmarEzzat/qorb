import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shafy/core/server/collections.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/app_spacing.dart';

/// الحالات اللي الشاشة بتعرضها. الترتيب في [_state] هو اللي بيحدد الأولوية.
enum _ReviewState { expired, rejected, suspended, review }

class _Texts {
  final String appBar;
  final String headline;
  final String sub;
  const _Texts(this.appBar, this.headline, this.sub);
}

class _Plan {
  final String name;
  final double price;
  final String tag;
  final String periodLabel;
  const _Plan(this.name, this.price, this.tag, [this.periodLabel = '']);
}

class ApplicationReviewScreen extends StatefulWidget {
  static const String route = "ApplicationReviewScreen";

  /// 'pending' | 'contacted' | 'negotiating' | 'awaitingDocuments' |
  /// 'rejected' | 'suspended' | 'expired'
  final String applicationStatus;
  final bool isApproved;
  final bool isActive;
  final String rejectionReason;

  /// 'doctor' | 'organization_admin'
  final String role;
  final DateTime? subscriptionEndDate;

  /// دكتور تابع لمؤسسة: اشتراك المؤسسة هو اللي انتهى، فمفيش باقات ولا دفع،
  /// والرسالة اللي جاية في [rejectionReason] هي اللي بتتعرض.
  final bool isOrgDoctor;

  const ApplicationReviewScreen({
    super.key,
    required this.applicationStatus,
    required this.isApproved,
    required this.isActive,
    required this.rejectionReason,
    required this.role,
    this.subscriptionEndDate,
    this.isOrgDoctor = false,
  });

  @override
  State<ApplicationReviewScreen> createState() =>
      _ApplicationReviewScreenState();
}

class _ApplicationReviewScreenState extends State<ApplicationReviewScreen> {
  // الباقة اللي المستخدم ضغط عليها (لسه ما اتأكدتش)
  String? _selectedPlanName;
  double? _selectedPlanPrice;

  // الباقة اللي اتحفظت فعلاً في Firestore
  String? _savedPlanName;
  double? _savedPlanPrice;

  bool _isSavingPlan = false;

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _plansStream;
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _payStream;

  bool get _isOrgAdmin => widget.role == 'organization_admin';

  @override
  void initState() {
    super.initState();
    _plansStream = FirebaseFirestore.instance
        .collection(AppCollections.systemConfig)
        .doc(AppCollections.subscriptionsPlansDoc)
        .snapshots();
    _payStream = FirebaseFirestore.instance
        .collection(AppCollections.systemConfig)
        .doc('payments')
        .snapshots();

    if (!widget.isOrgDoctor) _loadSavedPlan();
  }

  // ───────────────────────── Helpers ─────────────────────────

  /// -1 = مفيش تاريخ نهاية لسه (حساب جديد) ومينفعش يبان منتهي.
  int get _remainingDays {
    final end = widget.subscriptionEndDate;
    if (end == null) return -1;
    final diff = end.difference(DateTime.now());
    if (diff <= Duration.zero) return 0;
    // ceil بالساعات: لو فاضل 23 ساعة يظهر يوم واحد مش "منتهي"
    return (diff.inHours / 24).ceil();
  }

  bool get _hasRealSubscriptionDate => widget.subscriptionEndDate != null;

  bool get _isExpiredStatus {
    if (widget.applicationStatus == 'expired') return true;
    if (_hasRealSubscriptionDate && _remainingDays == 0) return true;
    return false;
  }

  _ReviewState get _state {
    const reviewStatuses = {
      'pending', 'contacted', 'negotiating', 'awaitingDocuments',
    };
    final s = widget.applicationStatus;

    // الترتيب مهم: مرفوض ← موقوف ← منتهي ← قيد المراجعة
    if (s == 'rejected') return _ReviewState.rejected;
    if (s == 'suspended' ||
        (!widget.isActive && !reviewStatuses.contains(s))) {
      return _ReviewState.suspended;
    }
    if (_isExpiredStatus) return _ReviewState.expired;
    return _ReviewState.review;
  }

  String _str(Object? v) => (v ?? '').toString().trim();

  String _fmtPrice(double p) =>
      p == p.roundToDouble() ? p.toStringAsFixed(0) : p.toStringAsFixed(2);

  void _toast(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? Colors.red.shade700 : Colors.teal,
      ),
    );
  }

  _Texts _texts(_ReviewState s) {
    if (widget.isOrgDoctor) {
      return _Texts(
        "اشتراك المؤسسة غير فعّال ⚠️",
        "تعذر الدخول حالياً",
        widget.rejectionReason.isNotEmpty
            ? widget.rejectionReason
            : "يرجى التواصل مع إدارة المؤسسة التابع لها لتجديد الاشتراك.",
      );
    }

    final who = _isOrgAdmin ? "مؤسستك" : "حسابك";

    switch (s) {
      case _ReviewState.expired:
        return _Texts(
          "انتهت فترة الاشتراك ⚠️",
          _isOrgAdmin
              ? "انتهت فترة اشتراك مؤسستك"
              : "انتهت فترة اشتراكك الحالية",
          "اختر باقة وأرسل إيصال التحويل لتجديد الاشتراك.",
        );
      case _ReviewState.rejected:
        return const _Texts(
          "طلب الانضمام مرفوض ❌",
          "عذراً، تعذر قبول الطلب حالياً",
          "يرجى مراجعة سبب الرفض الموضّح أدناه واستيفاء الشروط المطلوبة:",
        );
      case _ReviewState.suspended:
        return _Texts(
          "الحساب غير مفعّل ⚠️",
          "$who غير نشط حالياً",
          "يرجى التواصل مع إدارة منصة Qorb لتفعيله وإكمال الاشتراك.",
        );
      case _ReviewState.review:
        switch (widget.applicationStatus) {
          case 'contacted':
            return const _Texts(
              "الطلب قيد المراجعة ⏳",
              "تواصل معك فريق Qorb",
              "تابع المحادثة مع ممثل خدمة العملاء لإكمال طلبك.",
            );
          case 'negotiating':
            return const _Texts(
              "الطلب قيد المراجعة ⏳",
              "جاري الاتفاق على تفاصيل الاشتراك",
              "فريق Qorb يتواصل معك حالياً، ويمكنك مراجعة الباقات وبيانات الدفع أدناه.",
            );
          case 'awaitingDocuments':
            return const _Texts(
              "الطلب قيد المراجعة ⏳",
              "في انتظار مستنداتك",
              "يرجى إرسال المستندات المطلوبة لفريق Qorb عبر الواتساب لاستكمال التحقق.",
            );
          default:
            return _Texts(
              "الطلب قيد المراجعة ⏳",
              "طلبك قيد المراجعة",
              "شكراً لانضمامك لمنصة Qorb. يتم حالياً التحقق من بياناتك ومستنداتك لتفعيل $who، وسيتواصل معك أحد ممثلي خدمة العملاء.",
            );
        }
    }
  }

  Color _accent(_ReviewState s) {
    switch (s) {
      case _ReviewState.expired:
      case _ReviewState.rejected:
        return Colors.red.shade700;
      case _ReviewState.suspended:
        return Colors.orange.shade800;
      case _ReviewState.review:
        return AppColors.blueColor;
    }
  }

  Color _softBg(_ReviewState s) {
    switch (s) {
      case _ReviewState.expired:
      case _ReviewState.rejected:
        return Colors.red.shade50;
      case _ReviewState.suspended:
        return Colors.orange.shade50;
      case _ReviewState.review:
        return Colors.blue.shade50;
    }
  }

  Color _headlineColor(_ReviewState s) {
    switch (s) {
      case _ReviewState.expired:
      case _ReviewState.rejected:
        return Colors.red.shade900;
      case _ReviewState.suspended:
        return Colors.orange.shade900;
      case _ReviewState.review:
        return AppColors.blueColor;
    }
  }

  IconData _icon(_ReviewState s) {
    switch (s) {
      case _ReviewState.expired:
        return Icons.timer_off_outlined;
      case _ReviewState.rejected:
        return Icons.cancel_outlined;
      case _ReviewState.suspended:
        return Icons.block_outlined;
      case _ReviewState.review:
        return Icons.hourglass_top_outlined;
    }
  }

  // ───────────────────────── Firestore ─────────────────────────

  /// المستند اللي بتتكتب فيه الباقة: وثيقة المستخدم، أو المؤسسة لو أدمن.
  Future<DocumentReference<Map<String, dynamic>>?> _targetRef() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;

    final userRef =
    FirebaseFirestore.instance.collection(AppCollections.users).doc(uid);
    if (!_isOrgAdmin) return userRef;

    final userDoc = await userRef.get();
    final orgId = _str(userDoc.data()?['organizationId']);
    if (orgId.isEmpty) return null;

    return FirebaseFirestore.instance
        .collection(AppCollections.organizations)
        .doc(orgId);
  }

  /// قراءة الباقة المحفوظة قبل كده عشان ما تضيعش لما الشاشة تتفتح تاني.
  Future<void> _loadSavedPlan() async {
    try {
      final ref = await _targetRef();
      if (ref == null) return;
      final data = (await ref.get()).data();
      final name = _str(data?['selectedPlanName']);
      final price = (data?['selectedPlanPrice'] as num?)?.toDouble();
      if (!mounted || name.isEmpty || price == null) return;
      setState(() {
        _savedPlanName = name;
        _savedPlanPrice = price;
        _selectedPlanName = name;
        _selectedPlanPrice = price;
      });
    } catch (_) {
      // قراءة اختيارية، لو فشلت الشاشة تشتغل عادي
    }
  }

  Future<void> _confirmPlan() async {
    final name = _selectedPlanName;
    final price = _selectedPlanPrice;
    if (_isSavingPlan || name == null || price == null) return;

    setState(() => _isSavingPlan = true);
    try {
      final ref = await _targetRef();
      if (ref == null) {
        _toast("تعذر تحديد حسابك، حاول مرة أخرى.", error: true);
        return;
      }

      // ملحوظة: اختيار الباقة طلب فقط، والتفعيل بيتم من الداشبورد بس.
      // مش بنكتب subscriptionActive من هنا خالص.
      await ref.set({
        'selectedPlanName': name,
        'selectedPlanPrice': price,
        'selectedPlanDate': FieldValue.serverTimestamp(),
        'subscriptionRequestStatus': 'pending',
      }, SetOptions(merge: true));

      if (!mounted) return;
      setState(() {
        _savedPlanName = name;
        _savedPlanPrice = price;
      });
      _toast("تم إرسال طلب الاشتراك في \"$name\" (${_fmtPrice(price)} ج.م) 📌");
    } catch (_) {
      _toast("تعذر حفظ الباقة، تأكد من الاتصال وحاول مرة أخرى.", error: true);
    } finally {
      if (mounted) setState(() => _isSavingPlan = false);
    }
  }

  Future<void> _signOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("تسجيل الخروج"),
        content: const Text("هل تريد تسجيل الخروج من حسابك؟"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("إلغاء"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("خروج"),
          ),
        ],
      ),
    );
    if (ok == true) {
      await FirebaseAuth.instance.signOut();
    }
  }

  // ───────────────────────── WhatsApp ─────────────────────────

  Future<void> _copyNumberFallback(String number) async {
    await Clipboard.setData(ClipboardData(text: number));
    _toast("تم نسخ رقم الواتساب: $number 📋");
  }

  Future<void> _openWhatsAppDirect({
    required String whatsappNumber,
    required String defaultMessage,
    required String doctorOrOrgName,
    required String doctorOrOrgEmail,
  }) async {
    final digits = whatsappNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      _toast("رقم الواتساب غير متاح حالياً.", error: true);
      return;
    }
    final formattedNumber = digits.startsWith('0') ? '2$digits' : digits;

    final planName = _savedPlanName ?? _selectedPlanName;
    final planPrice = _savedPlanPrice ?? _selectedPlanPrice;
    final planInfo = planName != null && planPrice != null
        ? "\n📌 الباقة المختارة: $planName (${_fmtPrice(planPrice)} ج.م)"
        : "";

    final fullMessage = "$defaultMessage\n\n"
        "👤 اسم المقدم: $doctorOrOrgName\n"
        "✉️ البريد الإلكتروني: $doctorOrOrgEmail"
        "$planInfo";

    final url = Uri.parse(
        "https://wa.me/$formattedNumber?text=${Uri.encodeComponent(fullMessage)}");

    try {
      // من غير canLaunchUrl: على Android 11+ بيرجع false حتى لو الواتساب موجود
      final launched =
      await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!launched) await _copyNumberFallback(digits);
    } catch (_) {
      await _copyNumberFallback(digits);
    }
  }

  // ───────────────────────── Plans parsing ─────────────────────────

  List<_Plan> _parsePlans(Map<String, dynamic> data) {
    final audienceKey = _isOrgAdmin ? 'organization' : 'doctor';
    final plans = <_Plan>[];

    double? readPrice(Map values, List<String> keys) {
      for (final key in keys) {
        final value = values[key];
        if (value is num) return value.toDouble();
        final parsed = num.tryParse('${value ?? ''}')?.toDouble();
        if (parsed != null) return parsed;
      }
      return null;
    }

    String periodLabel(Object? raw, String name) {
      final value = _str(raw).toLowerCase();
      final rawNumber = num.tryParse(value);
      final normalized = '$value $name'.toLowerCase();
      if ((rawNumber != null && rawNumber >= 12) ||
          RegExp(r'year|annual|yearly|سنوي|سنوية|سنه|سنة|12\s*(month|شهر)')
              .hasMatch(normalized)) {
        return 'سنوي';
      }
      if (RegExp(r'month|monthly|شهري|شهرية|شهر').hasMatch(normalized)) {
        return 'شهري';
      }
      return '';
    }

    String withPeriod(String name, String period) {
      if (period.isEmpty || name.contains(period)) return name;
      return '$name - $period';
    }

    void addPlan(String name, double? price, String tag, String period) {
      if (price == null) return;
      final displayName = period == 'سنوي' ? withPeriod(name, period) : name;
      plans.add(_Plan(displayName, price, tag, period));
    }

    final raw = data['plans'];
    if (raw is List) {
      for (final item in raw) {
        if (item is! Map) continue;
        final audience = _str(item['audience'] ?? 'all');
        if (audience != 'all' && audience != audienceKey) continue;

        final name = _str(item['name'] ?? item['title'] ?? 'باقة جديدة');
        final tag = _str(item['tag'] ?? item['description']);
        final nestedPrices = item['prices'] is Map
            ? item['prices'] as Map
            : (item['pricing'] is Map ? item['pricing'] as Map : const {});

        final monthlyPrice = readPrice(item, [
              'monthlyPrice', 'monthPrice', 'monthly_price', 'priceMonthly',
              'monthly', 'month',
            ]) ??
            readPrice(nestedPrices, ['monthly', 'month']);
        final yearlyPrice = readPrice(item, [
              'yearlyPrice', 'annualPrice', 'yearPrice', 'yearly_price',
              'annual_price', 'priceYearly', 'yearly', 'annual', 'year',
            ]) ??
            readPrice(nestedPrices, ['yearly', 'annual', 'year']);
        final genericPrice = readPrice(item, ['price', 'amount', 'value']);
        final genericPeriod = periodLabel(
          item['billingPeriod'] ??
              item['billingCycle'] ??
              item['period'] ??
              item['duration'] ??
              item['durationMonths'] ??
              item['durationType'] ??
              item['interval'] ??
              item['type'],
          name,
        );

        if (monthlyPrice != null || yearlyPrice != null) {
          var effectiveMonthlyPrice = monthlyPrice;
          var effectiveYearlyPrice = yearlyPrice;
          if (genericPrice != null && genericPeriod == 'شهري') {
            effectiveMonthlyPrice ??= genericPrice;
          } else if (genericPrice != null && genericPeriod == 'سنوي') {
            effectiveYearlyPrice ??= genericPrice;
          } else if (genericPrice != null && genericPeriod.isEmpty &&
              yearlyPrice != null && monthlyPrice == null) {
            // Older dashboard documents may keep the monthly amount in `price`
            // and add the annual amount beside it.
            effectiveMonthlyPrice = genericPrice;
          }
          addPlan(name, effectiveMonthlyPrice, tag, 'شهري');
          addPlan(name, effectiveYearlyPrice, tag, 'سنوي');
          continue;
        }

        addPlan(name, genericPrice, tag, genericPeriod);
      }
    }

    if (plans.isEmpty) {
      // صيغة قديمة للوثيقة، مع دعم أسعارها الشهرية والسنوية.
      Object? firstOf(List<String> keys) {
        for (final key in keys) {
          if (data[key] != null) return data[key];
        }
        return null;
      }

      void legacy(
        List<String> nameKeys,
        List<String> monthlyPriceKeys,
        List<String> yearlyPriceKeys,
        String fallbackName,
        String audience,
      ) {
        if (audience != audienceKey) return;
        final name = _str(firstOf(nameKeys) ?? fallbackName);
        final monthlyPrice = readPrice(data, monthlyPriceKeys);
        final yearlyPrice = readPrice(data, yearlyPriceKeys);
        addPlan(name, monthlyPrice, '', 'شهري');
        addPlan(name, yearlyPrice, '', 'سنوي');
      }

      legacy(
        ['basicName', 'basic_name'],
        ['basicMonthlyPrice', 'basicPrice', 'basic'],
        ['basicYearlyPrice', 'basicAnnualPrice', 'basicYearPrice'],
        'الباقة الأساسية',
        'doctor',
      );
      legacy(
        ['proName', 'pro_name'],
        ['proMonthlyPrice', 'proPrice', 'pro'],
        ['proYearlyPrice', 'proAnnualPrice', 'proYearPrice'],
        'الباقة الاحترافية',
        'doctor',
      );
      legacy(
        ['enterpriseName', 'enterprise_name'],
        ['enterpriseMonthlyPrice', 'enterprisePrice', 'enterprise'],
        ['enterpriseYearlyPrice', 'enterpriseAnnualPrice'],
        'باقة المجمعات والمؤسسات',
        'organization',
      );
    }

    return plans;
  }

  // ───────────────────────── UI pieces ─────────────────────────

  Widget _loadingCard() {
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      ),
    );
  }

  Widget _infoCard(String message) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Text(
        message,
        style:
        TextStyle(fontSize: 13, color: Colors.grey.shade700, height: 1.5),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _copyBox({
    required String label,
    required String value,
    required String copyLabel,
    required String toastMessage,
    Color valueColor = Colors.teal,
    double valueSize = 15,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: Colors.grey.shade800,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: valueSize,
                    color: valueColor,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: value));
                  _toast(toastMessage);
                },
                icon: const Icon(Icons.copy, size: 14),
                label: Text(copyLabel, style: const TextStyle(fontSize: 11)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _header(_ReviewState state) {
    final t = _texts(state);
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _softBg(state),
            shape: BoxShape.circle,
          ),
          child: Icon(_icon(state), size: 60, color: _accent(state)),
        ),
        AppSpacing.hMD,
        Text(
          t.headline,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _headlineColor(state),
          ),
          textAlign: TextAlign.center,
        ),
        AppSpacing.hSM,
        Text(
          t.sub,
          style:
          TextStyle(fontSize: 13, color: Colors.grey.shade700, height: 1.5),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _rejectionCard() {
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: Colors.red.shade700, size: 20),
              const SizedBox(width: 8),
              Text(
                "سبب عدم القبول المسجل إدارياً:",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.red.shade900,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            widget.rejectionReason.isNotEmpty
                ? widget.rejectionReason
                : "لم يتم استيفاء المستندات أو الأوراق الرسمية المطلوبة.",
            style: TextStyle(
              fontSize: 13,
              color: Colors.red.shade800,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _subscriptionCard() {
    final days = _remainingDays;
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: Colors.teal.shade50,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
        border: Border.all(color: Colors.teal.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, color: Colors.teal, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "حالة الاشتراك الحالية:",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: Colors.teal,
                  ),
                ),
                Text(
                  days > 0
                      ? "باقي $days يوماً على نهاية الاشتراك ⏳"
                      : "انتهى وقت الاشتراك، يرجى التجديد الآن ⚠️",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: days > 0 ? Colors.teal.shade900 : Colors.red.shade800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _plansSection() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _plansStream,
      builder: (context, planSnap) {
        if (planSnap.hasError) {
          return _infoCard("تعذر تحميل الباقات حالياً، حاول مرة أخرى لاحقاً.");
        }
        if (!planSnap.hasData) return _loadingCard();

        final plans = _parsePlans(planSnap.data?.data() ?? {});
        if (plans.isEmpty) {
          return _infoCard(
              "لا توجد باقات متاحة حالياً، تواصل معنا عبر الواتساب للاشتراك.");
        }

        final hasPendingChange = _selectedPlanName != null &&
            (_selectedPlanName != _savedPlanName ||
                _selectedPlanPrice != _savedPlanPrice);
        final isSaved = _savedPlanName != null && !hasPendingChange;

        return Container(
          width: double.infinity,
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppSizes.radiusLG),
            border: Border.all(color: Colors.teal.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.star_outline, color: Colors.teal, size: 22),
                  SizedBox(width: 8),
                  Text(
                    "اختر باقة الاشتراك المناسبة لك 💎",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.blueColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                "حدد الباقة ثم اضغط تأكيد لإرسال طلبك للإدارة:",
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              const Divider(height: 20),
              ...plans.map((p) {
                final isSelected = _selectedPlanName == p.name;
                return GestureDetector(
                  onTap: _isSavingPlan
                      ? null
                      : () => setState(() {
                    _selectedPlanName = p.name;
                    _selectedPlanPrice = p.price;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color:
                      isSelected ? Colors.teal.shade50 : Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected ? Colors.teal : Colors.grey.shade300,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isSelected
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: isSelected ? Colors.teal : Colors.grey,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: isSelected
                                      ? Colors.teal.shade900
                                      : Colors.black,
                                ),
                              ),
                              if (p.tag.isNotEmpty)
                                Text(
                                  p.tag,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Text(
                          "${_fmtPrice(p.price)} ج.م${p.periodLabel.isEmpty ? '' : ' / ${p.periodLabel}'}",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Colors.teal.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              if (hasPendingChange) ...[
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _isSavingPlan ? null : _confirmPlan,
                    child: _isSavingPlan
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                        : Text(
                      "تأكيد طلب الاشتراك في \"$_selectedPlanName\"",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
              if (isSaved)
                Text(
                  "تم إرسال طلبك لباقة \"$_savedPlanName\". حوّل الرسوم وأرسل الإيصال عبر الواتساب ليتم التفعيل بعد المراجعة.",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.teal.shade800,
                    height: 1.4,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _paymentSection() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _payStream,
      builder: (context, paySnap) {
        if (paySnap.hasError) {
          return _infoCard("تعذر تحميل بيانات الدفع حالياً، حاول مرة أخرى لاحقاً.");
        }
        if (!paySnap.hasData) return _loadingCard();

        final payData = paySnap.data?.data() ?? {};

        // مفيش قيم افتراضية للأرقام: لو مش موجودة في Firestore منعرضش حاجة
        final number = _str(payData['accountNumber']);
        final instapay = _str(payData['instapayAddress']);
        final bankName = _str(payData['bankName']);
        final accountHolder = _str(payData['accountHolder']);
        final iban = _str(payData['iban']);
        final whatsappNumber = _str(payData['whatsappNumber']).isNotEmpty
            ? _str(payData['whatsappNumber'])
            : number;

        final defaultMessage = _str(payData['defaultMessage']).isNotEmpty
            ? _str(payData['defaultMessage'])
            : 'مرحباً، أود تأكيد الاشتراك وإرسال إيصال التحويل لإكمال تفعيل الحساب.';
        final instructions = _str(payData['instructions']).isNotEmpty
            ? _str(payData['instructions'])
            : 'يرجى تحويل رسوم الاشتراك المعتمدة وإرسال الإيصال عبر الواتساب ليتم تفعيل الحساب بعد المراجعة.';

        if (number.isEmpty &&
            instapay.isEmpty &&
            iban.isEmpty &&
            whatsappNumber.isEmpty) {
          return _infoCard("بيانات الدفع غير متاحة حالياً، يرجى التواصل مع الإدارة.");
        }

        final currentUser = FirebaseAuth.instance.currentUser;
        final displayName = _str(currentUser?.displayName);
        final userEmail = _str(currentUser?.email);
        final userName = displayName.isNotEmpty
            ? displayName
            : (userEmail.isNotEmpty ? userEmail : 'مقدم الخدمة');

        return Container(
          width: double.infinity,
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppSizes.radiusLG),
            border: Border.all(color: Colors.blue.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.payments_outlined,
                      color: AppColors.blueColor, size: 22),
                  SizedBox(width: 8),
                  Text(
                    "طرق التحويل المتاحة 💳",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.blueColor,
                    ),
                  ),
                ],
              ),
              const Divider(height: 20),
              if (number.isNotEmpty)
                _copyBox(
                  label: "📱 المحفظة الإلكترونية (فودافون كاش):",
                  value: number,
                  copyLabel: "نسخ الرقم",
                  toastMessage: "تم نسخ رقم فودافون كاش 📋",
                ),
              if (instapay.isNotEmpty)
                _copyBox(
                  label: "⚡ إنستا باي (InstaPay):",
                  value: instapay,
                  copyLabel: "نسخ العنوان",
                  toastMessage: "تم نسخ عنوان إنستا باي 📋",
                  valueColor: Colors.indigo,
                  valueSize: 14,
                ),
              if (iban.isNotEmpty)
                _copyBox(
                  label: bankName.isNotEmpty || accountHolder.isNotEmpty
                      ? "🏛️ ${bankName.isNotEmpty ? bankName : 'الحساب البنكي'}"
                      "${accountHolder.isNotEmpty ? ' (اسم الحساب: $accountHolder)' : ''}:"
                      : "🏛️ الحساب البنكي (IBAN):",
                  value: iban,
                  copyLabel: "نسخ",
                  toastMessage: "تم نسخ رقم الـ IBAN 📋",
                  valueColor: Colors.blueGrey,
                  valueSize: 12,
                ),
              const SizedBox(height: 2),
              Text(
                instructions,
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              if (whatsappNumber.isNotEmpty) ...[
                AppSpacing.hLG,
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF25D366),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () => _openWhatsAppDirect(
                      whatsappNumber: whatsappNumber,
                      defaultMessage: defaultMessage,
                      doctorOrOrgName: userName,
                      doctorOrOrgEmail:
                      userEmail.isNotEmpty ? userEmail : 'غير محدد',
                    ),
                    icon: const Icon(Icons.chat, color: Colors.white),
                    label: const Text(
                      "التواصل عبر الواتساب وتأكيد الباقة 💬",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  // ───────────────────────── Build ─────────────────────────

  @override
  Widget build(BuildContext context) {
    final state = _state;
    final t = _texts(state);

    // المرفوض ودكتور المؤسسة مايشوفوش الباقات ولا الدفع
    final showPayments =
        !widget.isOrgDoctor && state != _ReviewState.rejected;
    final showRejectionCard =
        !widget.isOrgDoctor && state == _ReviewState.rejected;
    final showSubscriptionCard =
        !widget.isOrgDoctor && widget.subscriptionEndDate != null;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: widget.isOrgDoctor
            ? Colors.orange.shade800
            : _accent(state),
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        title: Text(
          t.appBar,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            tooltip: "تسجيل الخروج",
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: _signOut,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.cardPadding,
        child: Column(
          children: [
            AppSpacing.hLG,
            _header(state),
            AppSpacing.hLG,
            if (showRejectionCard) ...[
              _rejectionCard(),
              AppSpacing.hLG,
            ],
            if (showSubscriptionCard) ...[
              _subscriptionCard(),
              AppSpacing.hLG,
            ],
            if (showPayments) ...[
              _plansSection(),
              AppSpacing.hLG,
              _paymentSection(),
            ],
            AppSpacing.hXL,
          ],
        ),
      ),
    );
  }
}