// lib/Screens/HomeScreens/Doctor_Home/doctor_list_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_card.dart';
import 'package:shafy/features/view_model/user_model.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/specializations.dart';

enum DoctorSort { topRated, lowestPrice, highestPrice }

class DoctorsListScreen extends StatefulWidget {
  static const String route = "DoctorsListScreen";
  const DoctorsListScreen({super.key});

  // كاش على مستوى التطبيق: من غيره كل فتحة للشاشة = لحد 100 قراءة Firestore.
  // الـ refresh (سحب لتحت / زرار) بيتخطاه.
  static List<UserModel>? _cache;
  static DateTime? _cacheAt;
  static const Duration _cacheTtl = Duration(minutes: 5);

  /// بعد تحديث عيادة الدكتور — نفرّغ الكاش عشان العنوان/السعر يتحدثوا.
  static void invalidateCache() {
    _cache = null;
    _cacheAt = null;
  }

  @override
  State<DoctorsListScreen> createState() => _DoctorsListScreenState();
}

class _DoctorsListScreenState extends State<DoctorsListScreen> {
  // بنحمّل دفعة واحدة ونرتّب/نفلتر على الجهاز، عشان الترتيب بالسعر والتقييم
  // يشتغل على كل الدكاترة مش على أول صفحة بس.
  static const int _fetchLimit = 100;

  final _searchController = TextEditingController();

  List<UserModel> _all = [];
  List<UserModel> _visible = [];
  bool _loading = true;
  bool _selectMode = false;

  String _selectedSpec = 'الكل';
  DoctorSort _sort = DoctorSort.topRated;
  RangeValues? _priceRange; // null = من غير فلتر سعر
  double _minRating = 0;
  bool _verifiedOnly = false;
  double _priceCeiling = 500;

  // فلتر المنطقة: المحافظة ثم المنطقة جواها. null = من غير فلتر.
  String? _governorate;
  String? _area;

  int get _activeFilterCount =>
      (_priceRange != null ? 1 : 0) +
          (_minRating > 0 ? 1 : 0) +
          (_verifiedOnly ? 1 : 0) +
          (_governorate != null ? 1 : 0) +
          (_area != null ? 1 : 0);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map && args['selectMode'] == true) {
      _selectMode = true;
    }
  }

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'DoctorsListScreen',
      screenClass: 'DoctorsListScreen',
    );
    _loadDoctors();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _normalizeText(String text) {
    return text
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[أإآ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll(RegExp(r'[\u064B-\u0652]'), '');
  }

  // ───────────────────────── Regions ─────────────────────────
  /// قيم مميّزة (من غير تكرار بعد التطبيع) ومرتّبة، من غير الفاضي.
  List<String> _distinct(Iterable<String?> values) {
    final seen = <String>{};
    final out = <String>[];
    for (final v in values) {
      final t = (v ?? '').trim();
      if (t.isEmpty) continue;
      if (seen.add(_normalizeText(t))) out.add(t);
    }
    out.sort();
    return out;
  }

  List<String> get _governorates => _distinct([
        for (final d in _all) ...[
          d.governorate,
          ...d.clinicGovernorates,
        ],
      ]);

  List<String> _areasFor(String? governorate) {
    final key = governorate == null ? null : _normalizeText(governorate);
    return _distinct([
      for (final d in _all)
        if (key == null ||
            _normalizeText(d.governorate ?? '') == key ||
            d.clinicGovernorates
                .any((g) => _normalizeText(g) == key)) ...[
          d.area,
          ...d.clinicAreas,
        ],
    ]);
  }

  bool _doctorInGovernorate(UserModel d, String govKey) {
    if (_normalizeText(d.governorate ?? '') == govKey) return true;
    return d.clinicGovernorates.any((g) => _normalizeText(g) == govKey);
  }

  bool _doctorInArea(UserModel d, String areaKey) {
    if (_normalizeText(d.area ?? '') == areaKey) return true;
    return d.clinicAreas.any((a) => _normalizeText(a) == areaKey);
  }

  // ───────────────────────── Data ─────────────────────────
  void _setDoctors(List<UserModel> doctors) {
    // أعلى سعر موجود، مقرّب لأقرب 50، يبقى سقف السلايدر
    var maxFee = 0.0;
    for (final d in doctors) {
      final f = d.displayFee;
      if (f != null && f > maxFee) maxFee = f;
    }
    final ceiling =
    maxFee <= 0 ? 500.0 : ((maxFee / 50).ceil() * 50).toDouble();

    if (!mounted) return;
    setState(() {
      _all = doctors;
      _priceCeiling = ceiling < 100 ? 100 : ceiling;
      if (_priceRange != null && _priceRange!.end > _priceCeiling) {
        _priceRange = RangeValues(_priceRange!.start, _priceCeiling);
      }

      // لو المحافظة/المنطقة المختارة مبقتش موجودة بعد التحديث، نشيل الفلتر
      if (_governorate != null) {
        final govKeys = _governorates.map(_normalizeText).toSet();
        if (!govKeys.contains(_normalizeText(_governorate!))) {
          _governorate = null;
          _area = null;
        }
      }
      if (_area != null) {
        final areaKeys = _areasFor(_governorate).map(_normalizeText).toSet();
        if (!areaKeys.contains(_normalizeText(_area!))) _area = null;
      }

      _loading = false;
    });
    _applyFilters();
  }

  Future<void> _loadDoctors({bool force = false}) async {
    final cached = DoctorsListScreen._cache;
    final at = DoctorsListScreen._cacheAt;
    if (!force &&
        cached != null &&
        at != null &&
        DateTime.now().difference(at) < DoctorsListScreen._cacheTtl) {
      _setDoctors(cached);
      return;
    }

    if (force) DoctorCard.invalidateLocationCache();

    setState(() => _loading = true);
    try {
      final col = FirebaseFirestore.instance.collection('users');

      var result =
      await col.where('role', isEqualTo: 'doctor').limit(_fetchLimit).get();
      if (result.docs.isEmpty) {
        result = await col
            .where('role', isEqualTo: 'Doctor')
            .limit(_fetchLimit)
            .get();
      }

      final doctors = result.docs
          .where((doc) => doc.data()['isDeleted'] != true)
          .map((doc) => UserModel.fromJson(doc.data(), doc.id))
          .where((d) =>
      d.listedInDoctorSearch != false &&
          (d.organizationId ?? '').isEmpty &&
          d.isApproved == true &&
          d.isActive != false &&
          d.subscriptionActive != false)
          .toList();

      DoctorsListScreen._cache = doctors;
      DoctorsListScreen._cacheAt = DateTime.now();
      _setDoctors(doctors);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر تحميل الأطباء: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ───────────────────────── Filter + Sort ─────────────────────────
  int _byRating(UserModel a, UserModel b) {
    final c = b.rating.compareTo(a.rating);
    return c != 0 ? c : b.ratingCount.compareTo(a.ratingCount);
  }

  int _byFee(UserModel a, UserModel b, {required bool ascending}) {
    final fa = a.displayFee;
    final fb = b.displayFee;
    if (fa == null && fb == null) return 0;
    if (fa == null) return 1; // اللي من غير سعر في الآخر دايمًا
    if (fb == null) return -1;
    return ascending ? fa.compareTo(fb) : fb.compareTo(fa);
  }

  void _applyFilters() {
    final query = _normalizeText(_searchController.text);
    final specs = _selectedSpec == 'الكل'
        ? null
        : (AppSpecializations.byCategory[_selectedSpec] ?? []);
    final govKey = _governorate == null ? null : _normalizeText(_governorate!);
    final areaKey = _area == null ? null : _normalizeText(_area!);

    final result = _all.where((d) {
      if (query.isNotEmpty) {
        final hit = _normalizeText(d.name ?? '').contains(query) ||
            _normalizeText(d.specialization ?? '').contains(query) ||
            _normalizeText(d.area ?? '').contains(query) ||
            _normalizeText(d.governorate ?? '').contains(query) ||
            d.clinicLocations.any((l) => _normalizeText(l).contains(query)) ||
            d.clinicAreas.any((a) => _normalizeText(a).contains(query)) ||
            d.clinicGovernorates
                .any((g) => _normalizeText(g).contains(query)) ||
            (d.phone ?? '').contains(query);
        if (!hit) return false;
      }
      if (specs != null && !specs.contains(d.specialization)) return false;
      if (_minRating > 0 && d.rating < _minRating) return false;
      if (_verifiedOnly && d.isVerified != true) return false;

      if (govKey != null && !_doctorInGovernorate(d, govKey)) {
        return false;
      }
      if (areaKey != null && !_doctorInArea(d, areaKey)) {
        return false;
      }

      final range = _priceRange;
      if (range != null) {
        final fee = d.displayFee;
        if (fee == null || fee < range.start || fee > range.end) return false;
      }
      return true;
    }).toList();

    result.sort((a, b) {
      if (_sort == DoctorSort.lowestPrice) {
        final c = _byFee(a, b, ascending: true);
        return c != 0 ? c : _byRating(a, b);
      }
      if (_sort == DoctorSort.highestPrice) {
        final c = _byFee(a, b, ascending: false);
        return c != 0 ? c : _byRating(a, b);
      }
      return _byRating(a, b);
    });

    setState(() => _visible = result);
  }

  void _resetFilters() {
    setState(() {
      _selectedSpec = 'الكل';
      _sort = DoctorSort.topRated;
      _priceRange = null;
      _minRating = 0;
      _verifiedOnly = false;
      _governorate = null;
      _area = null;
      _searchController.clear();
    });
    _applyFilters();
  }

  String _sortLabel(DoctorSort s) {
    switch (s) {
      case DoctorSort.topRated:
        return 'الأعلى تقييمًا';
      case DoctorSort.lowestPrice:
        return 'الأقل سعرًا';
      case DoctorSort.highestPrice:
        return 'الأعلى سعرًا';
    }
  }

  // ───────────────────────── Build ─────────────────────────
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      body: Column(
        children: [
          _buildHeader(l10n),
          _buildSpecChips(),
          _buildToolbar(),
          if (_activeFilterCount > 0) _buildActiveFilters(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final deepGreen = Color.lerp(AppColors.greenColor, Colors.black, 0.25)!;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.greenColor,
            Color.lerp(AppColors.greenColor, deepGreen, 0.5)!,
            deepGreen,
          ],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -35,
              right: -30,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              bottom: -25,
              left: -30,
              child: Container(
                width: 105,
                height: 105,
                decoration: BoxDecoration(
                  color: AppColors.blueColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                MediaQuery.of(context).padding.top + 10,
                16,
                18,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Material(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: () => Navigator.pop(context),
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.28),
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.qorbdoctors,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              isAr
                                  ? 'ابحث عن طبيبك واحجز بسهولة'
                                  : 'Find your doctor & book easily',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 36,
                        height: 36,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(11),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Image.asset(
                          'assets/images/qorb icon.png',
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.health_and_safety_rounded,
                            size: 18,
                            color: AppColors.greenColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.10),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => _applyFilters(),
                      decoration: InputDecoration(
                        hintText: 'ابحث بالاسم أو التخصص أو المنطقة...',
                        hintStyle: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 13.5,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.greenColor,
                        ),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: Color(0xFF64748B),
                                  size: 20,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  _applyFilters();
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 15),
                      ),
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

  Widget _buildSpecChips() {
    final keys = AppSpecializations.byCategory.keys.toList();
    return SizedBox(
      height: 52,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: keys.length + 1,
        itemBuilder: (context, index) {
          final spec = index == 0 ? 'الكل' : keys[index - 1];
          final selected = _selectedSpec == spec;
          return Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: GestureDetector(
              onTap: () {
                setState(() => _selectedSpec = spec);
                _applyFilters();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: selected ? AppColors.greenColor : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected
                        ? AppColors.greenColor
                        : Colors.grey.shade300,
                  ),
                ),
                child: Center(
                  child: Text(
                    spec,
                    style: TextStyle(
                      color: selected ? Colors.white : Colors.grey.shade700,
                      fontSize: 13,
                      fontWeight:
                      selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildToolbar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
      child: Row(
        children: [
          Text(
            '${_visible.length} طبيب',
            style: TextStyle(
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          const Spacer(),
          _toolbarButton(
            icon: Icons.swap_vert_rounded,
            label: _sortLabel(_sort),
            onTap: _openFilterSheet,
          ),
          const SizedBox(width: 8),
          _toolbarButton(
            icon: Icons.tune_rounded,
            label: 'تصفية',
            badge: _activeFilterCount,
            onTap: _openFilterSheet,
          ),
        ],
      ),
    );
  }

  Widget _toolbarButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    int badge = 0,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: AppColors.blueColor),
            const SizedBox(width: 5),
            Text(label,
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w600)),
            if (badge > 0) ...[
              const SizedBox(width: 6),
              Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.greenColor,
                  shape: BoxShape.circle,
                ),
                child: Text('$badge',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActiveFilters() {
    final chips = <Widget>[];

    Widget chip(String label, VoidCallback onRemove) => Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: InputChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        onDeleted: onRemove,
        deleteIconColor: Colors.grey.shade600,
        backgroundColor: Colors.white,
        side: BorderSide(color: Colors.grey.shade300),
        visualDensity: VisualDensity.compact,
      ),
    );

    if (_governorate != null) {
      chips.add(chip('المحافظة: $_governorate', () {
        // شيل المحافظة بيشيل المنطقة معاها لأنها تابعة لها
        setState(() {
          _governorate = null;
          _area = null;
        });
        _applyFilters();
      }));
    }
    if (_area != null) {
      chips.add(chip('المنطقة: $_area', () {
        setState(() => _area = null);
        _applyFilters();
      }));
    }
    if (_priceRange != null) {
      chips.add(chip(
        'السعر ${_priceRange!.start.round()} - ${_priceRange!.end.round()}',
            () {
          setState(() => _priceRange = null);
          _applyFilters();
        },
      ));
    }
    if (_minRating > 0) {
      chips.add(chip('تقييم $_minRating+', () {
        setState(() => _minRating = 0);
        _applyFilters();
      }));
    }
    if (_verifiedOnly) {
      chips.add(chip('موثّقون فقط', () {
        setState(() => _verifiedOnly = false);
        _applyFilters();
      }));
    }

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: chips,
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        itemCount: 4,
        itemBuilder: (_, __) => const _SkeletonCard(),
      );
    }

    if (_visible.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search_off_rounded,
                  size: 64, color: Colors.grey.shade300),
              const SizedBox(height: 12),
              const Text('مفيش أطباء مطابقين',
                  style:
                  TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 6),
              Text(
                'جرّب تغيّر البحث أو تشيل بعض الفلاتر.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: _resetFilters,
                child: const Text('مسح كل الفلاتر'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadDoctors(force: true),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: _visible.length,
        itemBuilder: (context, index) {
          return DoctorCard(
            doctor: _visible[index],
            index: index,
            selectMode: _selectMode,
            onSelect: (selected) => Navigator.pop(context, selected),
          );
        },
      ),
    );
  }

  // ───────────────────────── Filter sheet ─────────────────────────
  Future<void> _openFilterSheet() async {
    var tempSort = _sort;
    var tempRange = _priceRange ?? RangeValues(0, _priceCeiling);
    var tempRating = _minRating;
    var tempVerified = _verifiedOnly;
    String? tempGov = _governorate;
    String? tempArea = _area;

    // المحافظات بتتحسب مرة واحدة، والمناطق بتتحسب لكل محافظة مختارة
    final govOptions = _governorates;

    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            Widget sectionTitle(String t) => Padding(
              padding: const EdgeInsets.only(top: 18, bottom: 8),
              child: Text(t,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 14.5)),
            );

            final areaOptions =
            tempGov == null ? const <String>[] : _areasFor(tempGov);

            return Container(
              padding: EdgeInsets.fromLTRB(
                  20, 12, 20, MediaQuery.of(ctx).viewPadding.bottom + 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius:
                BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('ترتيب وتصفية',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 18)),

                    // الترتيب
                    sectionTitle('ترتيب حسب'),
                    Wrap(
                      spacing: 8,
                      children: DoctorSort.values.map((s) {
                        return ChoiceChip(
                          label: Text(_sortLabel(s)),
                          selected: tempSort == s,
                          selectedColor:
                          AppColors.greenColor.withValues(alpha: 0.18),
                          onSelected: (_) => setModal(() => tempSort = s),
                        );
                      }).toList(),
                    ),

                    // المحافظة
                    if (govOptions.isNotEmpty) ...[
                      sectionTitle('المحافظة'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          ChoiceChip(
                            label: const Text('الكل'),
                            selected: tempGov == null,
                            selectedColor:
                            AppColors.greenColor.withValues(alpha: 0.18),
                            onSelected: (_) => setModal(() {
                              tempGov = null;
                              tempArea = null;
                            }),
                          ),
                          for (final g in govOptions)
                            ChoiceChip(
                              label: Text(g),
                              selected: tempGov != null &&
                                  _normalizeText(tempGov!) ==
                                      _normalizeText(g),
                              selectedColor: AppColors.greenColor
                                  .withValues(alpha: 0.18),
                              onSelected: (_) => setModal(() {
                                tempGov = g;
                                tempArea = null; // المنطقة تابعة للمحافظة
                              }),
                            ),
                        ],
                      ),

                      // المنطقة (بعد اختيار المحافظة)
                      if (tempGov == null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'اختار المحافظة عشان تظهر المناطق',
                            style: TextStyle(
                                color: Colors.grey.shade500, fontSize: 12),
                          ),
                        )
                      else if (areaOptions.isNotEmpty) ...[
                        sectionTitle('المنطقة'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            ChoiceChip(
                              label: const Text('الكل'),
                              selected: tempArea == null,
                              selectedColor: AppColors.greenColor
                                  .withValues(alpha: 0.18),
                              onSelected: (_) =>
                                  setModal(() => tempArea = null),
                            ),
                            for (final a in areaOptions)
                              ChoiceChip(
                                label: Text(a),
                                selected: tempArea != null &&
                                    _normalizeText(tempArea!) ==
                                        _normalizeText(a),
                                selectedColor: AppColors.greenColor
                                    .withValues(alpha: 0.18),
                                onSelected: (_) =>
                                    setModal(() => tempArea = a),
                              ),
                          ],
                        ),
                      ],
                    ],

                    // السعر
                    sectionTitle('سعر الكشف'),
                    Text(
                      'من ${tempRange.start.round()} إلى ${tempRange.end.round()} جنيه',
                      style: TextStyle(
                          color: AppColors.greenColor,
                          fontWeight: FontWeight.w700),
                    ),
                    RangeSlider(
                      values: tempRange,
                      min: 0,
                      max: _priceCeiling,
                      divisions: (_priceCeiling / 50).round(),
                      activeColor: AppColors.greenColor,
                      labels: RangeLabels(
                        '${tempRange.start.round()}',
                        '${tempRange.end.round()}',
                      ),
                      onChanged: (v) => setModal(() => tempRange = v),
                    ),

                    // التقييم
                    sectionTitle('أقل تقييم'),
                    Wrap(
                      spacing: 8,
                      children: [0.0, 3.0, 4.0, 4.5].map((r) {
                        return ChoiceChip(
                          label: Text(r == 0 ? 'الكل' : '$r+'),
                          avatar: r == 0
                              ? null
                              : const Icon(Icons.star_rounded,
                              size: 16, color: Color(0xFFF5A623)),
                          selected: tempRating == r,
                          selectedColor:
                          AppColors.greenColor.withValues(alpha: 0.18),
                          onSelected: (_) => setModal(() => tempRating = r),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 6),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('أطباء موثّقون فقط'),
                      value: tempVerified,
                      activeColor: AppColors.greenColor,
                      onChanged: (v) => setModal(() => tempVerified = v),
                    ),

                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setModal(() {
                              tempSort = DoctorSort.topRated;
                              tempRange = RangeValues(0, _priceCeiling);
                              tempRating = 0;
                              tempVerified = false;
                              tempGov = null;
                              tempArea = null;
                            }),
                            style: OutlinedButton.styleFrom(
                              padding:
                              const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            child: const Text('إعادة ضبط'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.greenColor,
                              elevation: 0,
                              padding:
                              const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            child: const Text('عرض النتائج',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (applied == true) {
      setState(() {
        _sort = tempSort;
        _priceRange = (tempRange.start <= 0 && tempRange.end >= _priceCeiling)
            ? null
            : tempRange;
        _minRating = tempRating;
        _verifiedOnly = tempVerified;
        _governorate = tempGov;
        _area = tempArea;
      });
      _applyFilters();
    }
  }
}

// ───────────────────────── Loading placeholder ─────────────────────────
class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    Widget block(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(8),
      ),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    block(140, 16),
                    const SizedBox(height: 10),
                    block(90, 12),
                    const SizedBox(height: 10),
                    block(120, 12),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [block(80, 18), block(110, 40)],
          ),
        ],
      ),
    );
  }
}