// lib/Screens/organization/organization_home_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/auth/application_review_screen.dart';
import 'package:shafy/Screens/organization/organization_appointments_screen.dart';
import 'package:shafy/Screens/organization/organization_financial_dashboard_screen.dart';
import 'package:shafy/features/organization/model/organization_model.dart';
import 'package:shafy/features/organization/view_model/organization_cupit.dart';
import 'package:shafy/features/organization/view_model/organization_state.dart';
import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'package:shafy/features/view_model/auth_cubit.dart';
import 'package:shafy/Screens/organization/add_branch_screen.dart';
import 'package:shafy/Screens/organization/clinics_management_screen.dart';
import 'package:shafy/Screens/organization/register_organization_screen.dart';
import 'package:shafy/Screens/organization/organization_drawer.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/dialog_utils.dart';

class OrganizationHomeScreen extends StatefulWidget {
  static const String route = "OrganizationHomeScreen";
  const OrganizationHomeScreen({super.key});

  @override
  State<OrganizationHomeScreen> createState() =>
      _OrganizationHomeScreenState();
}

class _OrganizationHomeScreenState extends State<OrganizationHomeScreen> {
  OrganizationModel? _organization;
  OrganizationOverviewModel? _overview;
  List<AppointmentModel> _recentActivity = [];
  List<BranchModel> _branches = [];
  bool _branchesLoading = true;


  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'OrganizationHomeScreen',
      screenClass: 'OrganizationHomeScreen',
    );

    final organizationCubit = context.read<OrganizationCubit>();

    if (organizationCubit.myOrganization != null) {
      _organization = organizationCubit.myOrganization;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        _loadEverything(_organization!.id);
      });
    } else {
      organizationCubit.getMyOrganization();
    }
  }

  void _loadEverything(String organizationId) {
    setState(() => _branchesLoading = true);
    context.read<OrganizationCubit>().getBranches(organizationId);
    context.read<OrganizationCubit>().getOrganizationOverview(organizationId);
    context.read<OrganizationCubit>().getRecentActivity(organizationId);
  }

  Widget _statCard(String number, String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLG),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              Text(
                number,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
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
            IconButton(
              onPressed: () {
                if (_organization != null) _loadEverything(_organization!.id);
              },
              icon: const Icon(Icons.refresh),
            ),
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
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline,
                          size: 50, color: Colors.grey.shade400),
                      AppSpacing.hMD,
                      Text(state.message,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.grey)),
                      AppSpacing.hLG,
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.blueColor),
                        onPressed: () {
                          Navigator.pushNamedAndRemoveUntil(
                              context, RegisterOrganizationScreen.route, (r) => false);
                        },
                        child: const Text("أنشئ مؤسستك الآن",
                            style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                if (_organization != null) _loadEverything(_organization!.id);
              },
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ━━━ بانر لوحة أرباح وتقارير المؤسسة ━━━
                    GestureDetector(
                      onTap: () {
                        Navigator.pushNamed(
                            context, OrganizationFinancialDashboardScreen.route);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                          border: Border.all(color: Colors.teal.shade200),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.teal.withOpacity(0.06),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.teal.shade50,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.analytics_outlined,
                                  color: Colors.teal, size: 24),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "لوحة أرباح وتقارير المؤسسة 📊",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: AppColors.blueColor,
                                    ),
                                  ),
                                  Text(
                                    "متابعة دخل الفروع والعيادات الكلية بالرسوم البيانية",
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios,
                                color: Colors.teal, size: 16),
                          ],
                        ),
                      ),
                    ),

                    // ━━━ بانر حالة الاشتراك والتجديد المبكر للمؤسسة ━━━
                    // يظهر فقط عند وجود تاريخ اشتراك حقيقي (بدون +30 يوم وهمي).
                    if (_organization != null)
                      StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('organizations')
                            .doc(_organization!.id)
                            .snapshots(),
                        builder: (context, orgSnap) {
                          final orgData = orgSnap.data?.data() as Map<String, dynamic>? ?? {};
                          final planName = orgData['selectedPlanName'];
                          final subEndDate =
                              (orgData['subscriptionEndDate'] as Timestamp?)?.toDate();
                          final subActive = orgData['subscriptionActive'] == true;

                          if (subEndDate == null) {
                            return const SizedBox.shrink();
                          }

                          final displayPlan = (planName == null ||
                                  planName.toString().isEmpty)
                              ? 'باقة المؤسسات'
                              : planName.toString();
                          final diffDays = subEndDate.difference(DateTime.now()).inDays;
                          final remainingDays = diffDays > 0 ? diffDays : 0;
                          final ended = !subActive || remainingDays == 0;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.teal.shade50,
                              borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                              border: Border.all(color: Colors.teal.shade200),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.star_outline, color: Colors.teal, size: 24),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            "الباقة: $displayPlan",
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.teal),
                                          ),
                                          Text(
                                            ended
                                                ? "انتهى الاشتراك — يرجى التجديد ⚠️"
                                                : "باقي $remainingDays يوماً على نهاية الاشتراك ⏳",
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: ended
                                                  ? Colors.red.shade800
                                                  : Colors.teal.shade900,
                                            ),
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
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                    ),
                                    onPressed: () {
                                      Navigator.pushNamed(context, ApplicationReviewScreen.route);
                                    },
                                    icon: const Icon(Icons.refresh, color: Colors.white, size: 16),
                                    label: const Text("تجديد الاشتراك / اختيار باقة جديدة ⚡",
                                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                    // ━━━ إحصائيات سريعة ━━━
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.5,
                      children: [
                        _statCard(
                            "${_overview?.totalAppointmentsCount ?? 0}",
                            "إجمالي الحجوزات",
                            Icons.event_note,
                            AppColors.blueColor),
                        _statCard(
                            "${_overview?.todayAppointmentsCount ?? 0}",
                            "حجوزات اليوم",
                            Icons.today,
                            AppColors.greenColor),
                        _statCard("${_overview?.doctorsCount ?? 0}", "الأطباء",
                            Icons.people_alt_outlined, Colors.teal),
                        _statCard("${_overview?.clinicsCount ?? 0}", "العيادات",
                            Icons.medical_services_outlined, Colors.indigo),
                      ],
                    ),
                    AppSpacing.hXL,

                    // ━━━ الفروع (إدارة) ━━━
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("الفروع",
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        TextButton.icon(
                          onPressed: () async {
                            if (_organization == null) return;
                            await Navigator.pushNamed(
                              context,
                              AddBranchScreen.route,
                              arguments: _organization!.id,
                            );
                            if (context.mounted) _loadEverything(_organization!.id);
                          },
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text("إضافة فرع"),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_branchesLoading)
                      const Center(child: CircularProgressIndicator())
                    else if (_branches.isEmpty)
                      const Center(child: Text("لا توجد فروع مضافة حالياً"))
                    else
                      SizedBox(
                        height: 120,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _branches.length,
                          itemBuilder: (context, i) {
                            final b = _branches[i];
                            return GestureDetector(
                              onTap: () {
                                Navigator.pushNamed(
                                  context,
                                  ClinicsManagementScreen.route,
                                  arguments: {
                                    'branchId': b.id,
                                    'branchName': b.name,
                                    'organizationId': b.organizationId,
                                    'organizationName': _organization?.name ?? '',
                                  },
                                );
                              },
                              child: Container(
                                width: 160,
                                margin: const EdgeInsets.only(left: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius:
                                      BorderRadius.circular(AppSizes.radiusMD),
                                  border: Border.all(color: Colors.grey.shade200),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Icon(Icons.store_outlined, color: AppColors.blueColor),
                                        IconButton(
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                          icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                                          onPressed: () {
                                            DialogUtils.showDeleteConfirm(
                                              context: context,
                                              message: "حذف فرع \"${b.name}\" سيؤدي لمسح جميع عياداته ودكاترته. هل أنت متأكد؟",
                                              onConfirm: () async {
                                                await context.read<OrganizationCubit>().deleteBranch(b.id);
                                                if (_organization != null) {
                                                  _loadEverything(_organization!.id);
                                                }
                                              },
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(b.name,
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                        overflow: TextOverflow.ellipsis),
                                    Text(b.address,
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey.shade600),
                                        overflow: TextOverflow.ellipsis),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                    AppSpacing.hXL,

                    // ━━━ النشاط الأخير ━━━
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("آخر النشاطات",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        TextButton(
                          onPressed: () {
                            Navigator.pushNamed(context, OrganizationAppointmentsScreen.route);
                          },
                          child: const Text("عرض الكل"),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_recentActivity.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Text("لا توجد نشاطات حديثة"),
                        ),
                      )
                    else
                      ..._recentActivity.map((apt) => Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius:
                                  BorderRadius.circular(AppSizes.radiusMD),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor:
                                      AppColors.greenColor.withOpacity(0.1),
                                  child: const Icon(Icons.person_outline,
                                      color: AppColors.greenColor, size: 20),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(apt.patientName,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold)),
                                      Text(
                                          "مع د. ${apt.doctorName}${apt.clinicName != null ? ' — ${apt.clinicName}' : ''}",
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600)),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(apt.time,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13)),
                                    Text(apt.date,
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey.shade500)),
                                  ],
                                ),
                              ],
                            ),
                          )),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
