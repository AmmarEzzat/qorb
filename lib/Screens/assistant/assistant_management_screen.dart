import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/assistant/add_assistant_screen.dart';
import 'package:shafy/Screens/clinics/clinic_scope_picker.dart';
import 'package:shafy/features/assistant/model/assistnt_model.dart';
import 'package:shafy/features/assistant/view_model/assistant_cupit.dart';
import 'package:shafy/features/clinics/model/doctor_clinic_model.dart';
import 'package:shafy/features/clinics/view_model/clinics_cubit.dart'
    show fetchDoctorClinics;
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_Styles.dart';
import 'package:shafy/utils/dialog_utils.dart';

class AssistantsManagementScreen extends StatefulWidget {
  static const String route = "AssistantsManagementScreen";
  const AssistantsManagementScreen({super.key});

  @override
  State<AssistantsManagementScreen> createState() =>
      _AssistantsManagementScreenState();
}

class _AssistantsManagementScreenState
    extends State<AssistantsManagementScreen> {

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'AssistantsManagementScreen',
      screenClass: 'AssistantsManagementScreen',
    );
    context.read<AssistantCubit>().getAssistants();
  }

  Future<void> _showEditPermissionsSheet(
      Map<String, dynamic> assistant) async {
    final perms = Map<String, dynamic>.from(
        assistant['permissions'] ?? {});

    bool viewApt = perms['viewAppointments'] ?? true;
    bool manageApt = perms['manageAppointments'] ?? true;
    bool manageQueue = perms['manageWaitingList'] ?? true;

    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final clinics = await fetchDoctorClinics(uid);
    if (!mounted) return;
    var clinicIds = <String>{
      ...List<String>.from(assistant['assignedClinicIds'] ?? const [])
    };

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppSizes.radiusXXL))),
      builder: (_) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(AppSizes.spaceXL, AppSizes.spaceMD, AppSizes.spaceXL, AppSizes.spaceXXL),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: AppSizes.avatarMD, height: AppSizes.spaceXS,
                  decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
                ),
              ),
              AppSpacing.hLG,
              Row(
                children: [
                  CircleAvatar(
                      backgroundColor:
                      AppColors.blueColor.withOpacity(0.1),
                      child: Icon(Icons.person,
                          color: AppColors.blueColor, size: AppSizes.iconMD)),
                  AppSpacing.wMD,
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                            assistant['assistantName'] ?? '',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: AppSizes.lg,
                            )),
                        Text("تعديل الصلاحيات",
                            style: TextStyle(
                                color: Colors.grey,
                                fontSize: AppSizes.sm)),
                      ],
                    ),
                  ),
                ],
              ),
              AppSpacing.hXL,

              _permSwitch(
                title: "عرض المواعيد",
                subtitle: "جدول اليوم والمرضى الحاجزين",
                icon: Icons.calendar_today_outlined,
                value: viewApt,
                onChanged: (v) =>
                    setSheetState(() => viewApt = v),
              ),
              _permSwitch(
                title: "إدارة المواعيد",
                subtitle: "تأكيد وإلغاء وتعديل الحجوزات",
                icon: Icons.edit_calendar_outlined,
                value: manageApt,
                onChanged: (v) =>
                    setSheetState(() => manageApt = v),
              ),
              _permSwitch(
                title: "إدارة قائمة الانتظار",
                subtitle: "ترتيب المرضى وتحديث الحالات",
                icon: Icons.queue_outlined,
                value: manageQueue,
                onChanged: (v) =>
                    setSheetState(() => manageQueue = v),
              ),

              if (clinics.length > 1) ...[
                AppSpacing.hMD,
                Text("العيادات",
                    style: TextStyle(
                        fontWeight: FontWeight.w600, fontSize: AppSizes.md)),
                ClinicScopePicker(
                  clinics: clinics,
                  selectedIds: clinicIds,
                  onChanged: (v) => setSheetState(() => clinicIds = v),
                ),
              ],

              AppSpacing.hXL,

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(
                            vertical: AppSizes.spaceLG),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(AppSizes.radiusMD)),
                      ),
                      onPressed: () =>
                          Navigator.pop(context),
                      child: Text("إلغاء"),
                    ),
                  ),
                  AppSpacing.wMD,
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.blueColor,
                        padding: EdgeInsets.symmetric(
                            vertical: AppSizes.spaceLG),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(AppSizes.radiusMD)),
                      ),
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final cubit = context.read<AssistantCubit>();
                        Navigator.pop(context);

                        final ok = await cubit.updateAssistantPermissions(
                          invitationId: assistant['id'],
                          permissions: AssistantPermissions(
                            viewAppointments: viewApt,
                            manageAppointments: manageApt,
                            manageWaitingList: manageQueue,
                          ),
                          assignedClinicIds:
                              clinics.length > 1 ? clinicIds.toList() : null,
                        );

                        messenger.showSnackBar(SnackBar(
                          content: Text(ok
                              ? "✅ تم تحديث الصلاحيات"
                              : "❌ فشل الحفظ، راجع الرسالة في الشاشة"),
                          backgroundColor: ok ? Colors.green : Colors.red,
                        ));
                      },
                      child: Text("حفظ الصلاحيات",
                          style: TextStyle(color: Colors.white)),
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

  Widget _permSwitch({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: AppSizes.spaceMD),
      padding: EdgeInsets.symmetric(
          horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceMD),
      decoration: BoxDecoration(
        color: value
            ? AppColors.blueColor.withOpacity(0.05)
            : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(AppSizes.radiusMD),
        border: Border.all(
            color: value
                ? AppColors.blueColor.withOpacity(0.3)
                : Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(icon,
              color: value
                  ? AppColors.blueColor : Colors.grey,
              size: AppSizes.iconMD),
          AppSpacing.wMD,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: AppSizes.md,
                    )),
                Text(subtitle,
                    style: TextStyle(
                        color: Colors.grey, fontSize: AppSizes.xs)),
              ],
            ),
          ),
          Switch(
            value: value,
            activeColor: AppColors.blueColor,
            onChanged: onChanged,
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
        appBar: AppBar(
          backgroundColor: AppColors.blueColor,
          iconTheme: IconThemeData(color: Colors.white),
          centerTitle: true,
          title: Column(
            children: [
              Text("Assistants", style: AppStyles.semi20white),
              Text("الأسيستنتس", style: AppStyles.w800white),
            ],
          ),
          actions: [
            IconButton(
              onPressed: () async {
                await Navigator.pushNamed(
                    context, AddAssistantScreen.route);
                if (context.mounted) {
                  context.read<AssistantCubit>().getAssistants();
                }
              },
              icon: Icon(Icons.add, color: Colors.white),
            ),
          ],
        ),
        body: BlocConsumer<AssistantCubit, AssistantState>(
          listener: (context, state) {
            if (state is AssistantAdded) {
              context.read<AssistantCubit>().getAssistants();
            }
          },
          builder: (context, state) {
            if (state is AssistantLoading) {
              return Center(child: CircularProgressIndicator());
            }

            if (state is AssistantSuccess) {
              if (state.assistants.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.people_outline,
                          size: 80,
                          color: Colors.grey.shade300),
                      AppSpacing.hLG,
                      Text("لا يوجد أسيستنتس",
                          style: TextStyle(color: Colors.grey)),
                      AppSpacing.hLG,
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.blueColor),
                        onPressed: () => Navigator.pushNamed(
                            context, AddAssistantScreen.route),
                        icon: Icon(Icons.add, color: Colors.white, size: AppSizes.iconSM),
                        label: Text("إضافة أسيستنت",
                            style: TextStyle(color: Colors.white, fontSize: AppSizes.md)),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: AppSpacing.cardPadding,
                itemCount: state.assistants.length,
                itemBuilder: (_, i) {
                  final a = state.assistants[i];
                  final status = a['status'] ?? 'pending';
                  final isAccepted = status == 'accepted';
                  final isTerminated = status == 'terminated';
                  final isDeclined = status == 'declined';

                  return Container(
                    margin: AppSpacing.cardMarginBottom,
                    padding: AppSpacing.cardPadding,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppSizes.radiusLG),
                      border: (isTerminated || isDeclined)
                          ? Border.all(color: Colors.red.shade200)
                          : null,
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: isAccepted
                                  ? AppColors.blueColor
                                  .withOpacity(0.1)
                                  : (isTerminated || isDeclined)
                                  ? Colors.red.withOpacity(0.1)
                                  : Colors.orange
                                  .withOpacity(0.1),
                              child: Icon(
                                  isDeclined ? Icons.person_remove : Icons.person,
                                  color: isAccepted
                                      ? AppColors.blueColor
                                      : (isTerminated || isDeclined)
                                      ? Colors.red
                                      : Colors.orange, size: AppSizes.iconMD),
                            ),
                            AppSpacing.wMD,
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      a['assistantName'] ?? '',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: AppSizes.md,
                                      )),
                                  Text(
                                      a['assistantEmail'] ?? '',
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: AppSizes.sm,
                                      )),
                                  AppSpacing.hXS,
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: AppSizes.spaceSM, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: isAccepted
                                          ? Colors.green.shade50
                                          : (isTerminated || isDeclined)
                                          ? Colors.red.shade50
                                          : Colors.orange.shade50,
                                      borderRadius:
                                      BorderRadius.circular(AppSizes.radiusSM),
                                    ),
                                    child: Text(
                                        isAccepted
                                            ? "مفعّل ✅"
                                            : isTerminated
                                            ? "تم الإيقاف ❌"
                                            : isDeclined
                                            ? "تم رفض الدعوة ❌"
                                            : "في الانتظار ⏳",
                                        style: TextStyle(
                                          color: isAccepted
                                              ? Colors.green
                                              : (isTerminated || isDeclined)
                                              ? Colors.red
                                              : Colors.orange,
                                          fontSize: AppSizes.xs,
                                        )),
                                  ),
                                ],
                              ),
                            ),

                            // Buttons
                            if (!isTerminated)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Edit Permissions (Only if not declined)
                                  if (!isDeclined)
                                    IconButton(
                                      onPressed: () =>
                                          _showEditPermissionsSheet(a),
                                      icon: Icon(
                                          Icons.edit_outlined,
                                          color: AppColors.blueColor,
                                          size: AppSizes.iconMD),
                                      tooltip: "تعديل الصلاحيات",
                                    ),
                                  // Remove / Cancel
                                  IconButton(
                                    onPressed: () {
                                      DialogUtils.showDeleteConfirm(
                                        context: context,
                                        message: isDeclined
                                            ? "هل تريد مسح هذه الدعوة المرفوضة؟"
                                            : "هل تريد إيقاف صلاحيات "
                                            "${a['assistantName']}؟",
                                        onConfirm: () =>
                                            context.read<AssistantCubit>()
                                                .removeAssistant(a['id']),
                                      );
                                    },
                                    icon: Icon(
                                        isDeclined ? Icons.delete_outline : Icons.person_off_outlined,
                                        color: Colors.red,
                                        size: AppSizes.iconMD),
                                    tooltip: isDeclined ? "مسح الدعوة" : "إيقاف الأسيستنت",
                                  ),
                                ],
                              ),
                          ],
                        ),

                        // Permissions Preview لو مقبول
                        if (isAccepted) ...[
                          AppSpacing.hMD,
                          Divider(height: 1),
                          AppSpacing.hMD,
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _permBadge(
                                  "المواعيد",
                                  a['permissions']
                                  ['viewAppointments'] ?? false),
                              _permBadge(
                                  "إدارة المواعيد",
                                  a['permissions']
                                  ['manageAppointments'] ?? false),
                              _permBadge(
                                  "الانتظار",
                                  a['permissions']
                                  ['manageWaitingList'] ?? false),
                              _permBadge(
                                  (a['assignedClinicIds'] as List?)?.isNotEmpty == true
                                      ? "عيادات محددة"
                                      : "كل العيادات",
                                  true),
                            ],
                          ),
                        ],
                      ],
                    ),
                  );
                },
              );
            }
            return SizedBox();
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: "assistant_mgmt_fab",
          backgroundColor: AppColors.blueColor,
          onPressed: () => Navigator.pushNamed(
              context, AddAssistantScreen.route),
          icon: Icon(Icons.person_add_outlined,
              color: Colors.white),
          label: Text("إضافة أسيستنت",
              style: TextStyle(color: Colors.white)),
        ),
      ),
    );
  }

  Widget _permBadge(String label, bool value) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: AppSizes.spaceSM, vertical: 3),
      decoration: BoxDecoration(
        color: value
            ? Colors.green.shade50 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(AppSizes.radiusSM),
        border: Border.all(
            color: value
                ? Colors.green.shade200
                : Colors.grey.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
              value ? Icons.check : Icons.close,
              size: AppSizes.xs,
              color: value ? Colors.green : Colors.grey),
          SizedBox(width: 3),
          Text(label,
              style: TextStyle(
                fontSize: AppSizes.xs,
                color: value ? Colors.green : Colors.grey,
              )),
        ],
      ),
    );
  }
}
