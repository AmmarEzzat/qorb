// lib/Screens/organization/organization_home_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/auth/application_review_screen.dart';
import 'package:shafy/Screens/organization/add_branch_screen.dart';
import 'package:shafy/Screens/organization/clinics_management_screen.dart';
import 'package:shafy/Screens/organization/organization_appointments_screen.dart';
import 'package:shafy/Screens/organization/organization_docrors_screen.dart';
import 'package:shafy/Screens/organization/organization_drawer.dart';
import 'package:shafy/Screens/organization/organization_financial_dashboard_screen.dart';
import 'package:shafy/Screens/organization/organization_sent_invitations_screen.dart';
import 'package:shafy/Screens/organization/register_organization_screen.dart';
import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'package:shafy/features/organization/model/organization_model.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/organization/view_model/organization_state.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/appoinment_format.dart';
import 'package:shafy/utils/dialog_utils.dart';
import 'package:shafy/widget/home_action_grid.dart';

class OrganizationHomeScreen extends StatefulWidget {
  static const String route = "OrganizationHomeScreen";
  const OrganizationHomeScreen({super.key});

  @override
  State<OrganizationHomeScreen> createState() => _OrganizationHomeScreenState();
}

class _OrganizationHomeScreenState extends State<OrganizationHomeScreen> {
  OrganizationModel? _organization;
  OrganizationOverviewModel? _overview;
  List<AppointmentModel> _recentActivity = [];
  List<BranchModel> _branches = [];
  bool _branchesLoading = true;

  // stream المؤسسة بيتعمل مرة واحدة لكل id (مش جوه build)
  String? _orgStreamId;
  Stream<DocumentSnapshot<Map<String, dynamic>>>? _orgStream;

  Stream<DocumentSnapshot<Map<String, dynamic>>> _orgStreamFor(String id) {
    if (_orgStream == null || _orgStreamId != id) {
      _orgStreamId = id;
      _orgStream =
          FirebaseFirestore.instance.collection('organizations').doc(id).snapshots();
    }
    return _orgStream!;
  }

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'OrganizationHomeScreen',
      screenClass: 'OrganizationHomeScreen',
    );

    final cubit = context.read<OrganizationCubit>();
    if (cubit.myOrganization != null) {
      _organization = cubit.myOrganization;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _loadEverything(_organization!.id);
      });
    } else {
      cubit.getMyOrganization();
    }
  }

  void _loadEverything(String organizationId) {
    setState(() => _branchesLoading = true);
    final cubit = context.read<OrganizationCubit>();
    cubit.getBranches(organizationId);
    cubit.getOrganizationOverview(organizationId);
    cubit.getRecentActivity(organizationId);
  }

  void _reload() {
    final org = _organization;
    if (org != null) _loadEverything(org.id);
  }

  // ───────────────────────── Build ─────────────────────────
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6F8),
        drawer: OrganizationDrawer(organizationName: _organization?.name ?? ''),
        appBar: AppBar(
          backgroundColor: AppColors.blueColor,
          iconTheme: const IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Text(
            _organization?.name ?? "لوحة المؤسسة",
            style: AppStyles.semi20white,
          ),
          actions: [
            IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
          ],
        ),
        body: BlocConsumer<OrganizationCubit, OrganizationState>(
          listener: (context, state) {
            if (state is OrganizationLoaded) {
              setState(() => _organization = state.organization);
              _loadEverything(state.organization.id);
            }
            if (state is OrganizationOverviewLoaded) {
              setState(() => _overview = state.overview);
            }
            if (state is OrganizationRecentAppointmentsLoaded) {
              setState(() => _recentActivity = state.appointments);
            }
            if (state is BranchesLoaded) {
              setState(() {
                _branches = state.branches;
                _branchesLoading = false;
              });
            }
          },
          builder: (context, state) {
            if (state is OrganizationLoading && _organization == null) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is OrganizationError && _organization == null) {
              return _errorView(state.message);
            }

            return RefreshIndicator(
              onRefresh: () async => _reload(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _financialBanner(),
                    if (_organization != null) _subscriptionBanner(_organization!.id),
                    _statsGrid(),
                    const SizedBox(height: 16),
                    _quickActions(),
                    const SizedBox(height: 20),
                    _branchesSection(),
                    const SizedBox(height: 20),
                    _activitySection(),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _errorView(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 50, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.blueColor, elevation: 0),
              onPressed: () => Navigator.pushNamedAndRemoveUntil(
                  context, RegisterOrganizationScreen.route, (r) => false),
              child: const Text("أنشئ مؤسستك الآن",
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── Sections ─────────────────────────
  Widget _financialBanner() {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(
          context, OrganizationFinancialDashboardScreen.route),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.teal.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.teal.withValues(alpha: 0.07),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: Colors.teal.shade50, shape: BoxShape.circle),
              child: const Icon(Icons.analytics_outlined,
                  color: Colors.teal, size: 24),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("لوحة أرباح وتقارير المؤسسة 📊",
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppColors.blueColor)),
                  Text("دخل الفروع والعيادات من الكشوفات المنتهية",
                      style: TextStyle(color: Colors.grey, fontSize: 11)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.teal, size: 16),
          ],
        ),
      ),
    );
  }

  /// حالة الاشتراك: بتظهر بس لو فيه تاريخ نهاية حقيقي.
  Widget _subscriptionBanner(String orgId) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _orgStreamFor(orgId),
      builder: (context, snap) {
        final data = snap.data?.data() ?? {};
        final end = (data['subscriptionEndDate'] as Timestamp?)?.toDate();
        if (end == null) return const SizedBox.shrink();

        final plan = (data['selectedPlanName'] ?? '').toString();
        final displayPlan = plan.isEmpty ? 'باقة المؤسسات' : plan;
        final diff = end.difference(DateTime.now()).inDays;
        final remaining = diff > 0 ? diff : 0;
        final ended = data['subscriptionActive'] != true || remaining == 0;

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ended ? Colors.red.shade50 : Colors.teal.shade50,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: ended ? Colors.red.shade200 : Colors.teal.shade200),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.star_outline,
                      color: ended ? Colors.red : Colors.teal, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("الباقة: $displayPlan",
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: ended ? Colors.red : Colors.teal)),
                        Text(
                          ended
                              ? "انتهى الاشتراك — يرجى التجديد ⚠️"
                              : "باقي $remaining يوماً على نهاية الاشتراك ⏳",
                          style: TextStyle(
                              fontSize: 12,
                              color: ended
                                  ? Colors.red.shade800
                                  : Colors.teal.shade900),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.blueColor,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => Navigator.pushNamed(
                      context, ApplicationReviewScreen.route),
                  icon: const Icon(Icons.refresh, color: Colors.white, size: 16),
                  label: const Text("تجديد الاشتراك / اختيار باقة جديدة ⚡",
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _statCard(String number, String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.07),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 20),
              ),
              Text(number,
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 24, color: color)),
            ],
          ),
          Text(label,
              style:
              const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _statsGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _statCard("${_overview?.totalAppointmentsCount ?? 0}", "إجمالي الحجوزات",
            Icons.event_note, AppColors.blueColor),
        _statCard("${_overview?.todayAppointmentsCount ?? 0}", "حجوزات اليوم",
            Icons.today, AppColors.greenColor),
        _statCard("${_overview?.doctorsCount ?? 0}", "الأطباء",
            Icons.people_alt_outlined, Colors.teal),
        _statCard("${_overview?.clinicsCount ?? 0}", "العيادات",
            Icons.medical_services_outlined, Colors.indigo),
      ],
    );
  }

  Widget _quickActions() {
    return HomeActionGrid(actions: [
      HomeAction(
        icon: Icons.people_alt_outlined,
        label: 'الأطباء وشروطهم',
        color: Colors.teal,
        onTap: () =>
            Navigator.pushNamed(context, OrganizationDoctorsScreen.route),
      ),
      HomeAction(
        icon: Icons.event_note,
        label: 'الحجوزات',
        color: AppColors.blueColor,
        onTap: () =>
            Navigator.pushNamed(context, OrganizationAppointmentsScreen.route),
      ),
      HomeAction(
        icon: Icons.mark_email_unread_outlined,
        label: 'الدعوات المرسلة',
        color: Colors.orange,
        onTap: () => Navigator.pushNamed(
            context, OrganizationSentInvitationsScreen.route),
      ),
      HomeAction(
        icon: Icons.analytics_outlined,
        label: 'الأرباح والتقارير',
        color: Colors.indigo,
        onTap: () => Navigator.pushNamed(
            context, OrganizationFinancialDashboardScreen.route),
      ),
    ]);
  }

  Widget _sectionHeader(String title, {Widget? trailing}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _branchesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          "الفروع",
          trailing: TextButton.icon(
            onPressed: () async {
              final org = _organization;
              if (org == null) return;
              await Navigator.pushNamed(context, AddBranchScreen.route,
                  arguments: org.id);
              if (mounted) _loadEverything(org.id);
            },
            icon: const Icon(Icons.add, size: 18),
            label: const Text("إضافة فرع"),
          ),
        ),
        const SizedBox(height: 8),
        if (_branchesLoading)
          const Center(child: CircularProgressIndicator())
        else if (_branches.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: Text("لا توجد فروع مضافة حالياً",
                  style: TextStyle(color: Colors.grey)),
            ),
          )
        else
          for (final b in _branches) _branchTile(b),
      ],
    );
  }

  Widget _branchTile(BranchModel b) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.pushNamed(
            context,
            ClinicsManagementScreen.route,
            arguments: {
              'branchId': b.id,
              'branchName': b.name,
              'organizationId': b.organizationId,
              'organizationName': _organization?.name ?? '',
            },
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.blueColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.store_outlined,
                      color: AppColors.blueColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      if (b.address.isNotEmpty)
                        Text(b.address,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey.shade600)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'حذف الفرع',
                  icon: const Icon(Icons.delete_outline,
                      color: Colors.red, size: 20),
                  onPressed: () => DialogUtils.showDeleteConfirm(
                    context: context,
                    message:
                    "حذف فرع \"${b.name}\" سيؤدي لمسح جميع عياداته ودكاترته. هل أنت متأكد؟",
                    onConfirm: () async {
                      await context.read<OrganizationCubit>().deleteBranch(b.id);
                      _reload();
                    },
                  ),
                ),
                Icon(Icons.chevron_right, color: Colors.grey.shade400),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _activitySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          "آخر النشاطات",
          trailing: TextButton(
            onPressed: () => Navigator.pushNamed(
                context, OrganizationAppointmentsScreen.route),
            child: const Text("عرض الكل"),
          ),
        ),
        const SizedBox(height: 8),
        if (_recentActivity.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: Text("لا توجد نشاطات حديثة",
                  style: TextStyle(color: Colors.grey)),
            ),
          )
        else
          for (final apt in _recentActivity) _activityTile(apt),
      ],
    );
  }

  Widget _activityTile(AppointmentModel apt) {
    final clinic = (apt.clinicName ?? '').trim();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.greenColor.withValues(alpha: 0.1),
            child: const Icon(Icons.person_outline,
                color: AppColors.greenColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(apt.patientName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  "مع د. ${apt.doctorName}${clinic.isNotEmpty ? ' — $clinic' : ''}",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(formatTimeAr(apt.time),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13)),
              Text(formatDateAr(apt.date),
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
              const SizedBox(height: 4),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: apt.statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(apt.statusAr,
                    style: TextStyle(
                        color: apt.statusColor,
                        fontSize: 10,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}