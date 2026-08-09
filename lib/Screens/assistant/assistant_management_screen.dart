import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/Screens/assistant/add_assistant_screen.dart';
import 'package:shafy/features/assistant/model/assistnt_model.dart';
import 'package:shafy/features/assistant/view_model/assistant_cupit.dart';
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
    context.read<AssistantCubit>().getAssistants();
  }

  void _showEditPermissionsSheet(
      Map<String, dynamic> assistant) {
    final perms = Map<String, dynamic>.from(
        assistant['permissions'] ?? {});

    bool viewApt = perms['viewAppointments'] ?? true;
    bool manageApt = perms['manageAppointments'] ?? true;
    bool manageQueue = perms['manageWaitingList'] ?? true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(24))),
      builder: (_) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                      backgroundColor:
                      AppColors.blueColor.withOpacity(0.1),
                      child: Icon(Icons.person,
                          color: AppColors.blueColor)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                            assistant['assistantName'] ?? '',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            )),
                        Text("تعديل الصلاحيات",
                            style: TextStyle(
                                color: Colors.grey,
                                fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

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

              SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(
                            vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(12)),
                      ),
                      onPressed: () =>
                          Navigator.pop(context),
                      child: Text("إلغاء"),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.blueColor,
                        padding: EdgeInsets.symmetric(
                            vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        context.read<AssistantCubit>()
                            .updateAssistantPermissions(
                          invitationId: assistant['id'],
                          permissions: AssistantPermissions(
                            viewAppointments: viewApt,
                            manageAppointments: manageApt,
                            manageWaitingList: manageQueue,
                          ),
                        );
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(
                            content: Text("✅ تم تحديث الصلاحيات"),
                            backgroundColor: Colors.green));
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
      margin: EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.symmetric(
          horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: value
            ? AppColors.blueColor.withOpacity(0.05)
            : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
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
              size: 22),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    )),
                Text(subtitle,
                    style: TextStyle(
                        color: Colors.grey, fontSize: 11)),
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
                      SizedBox(height: 16),
                      Text("لا يوجد أسيستنتس",
                          style: TextStyle(color: Colors.grey)),
                      SizedBox(height: 16),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.blueColor),
                        onPressed: () => Navigator.pushNamed(
                            context, AddAssistantScreen.route),
                        icon: Icon(Icons.add, color: Colors.white),
                        label: Text("إضافة أسيستنت",
                            style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: EdgeInsets.all(16),
                itemCount: state.assistants.length,
                itemBuilder: (_, i) {
                  final a = state.assistants[i];
                  final status = a['status'] ?? 'pending';
                  final isAccepted = status == 'accepted';
                  final isTerminated = status == 'terminated';

                  return Container(
                    margin: EdgeInsets.only(bottom: 12),
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: isTerminated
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
                                  : isTerminated
                                  ? Colors.red.withOpacity(0.1)
                                  : Colors.orange
                                  .withOpacity(0.1),
                              child: Icon(Icons.person,
                                  color: isAccepted
                                      ? AppColors.blueColor
                                      : isTerminated
                                      ? Colors.red
                                      : Colors.orange),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      a['assistantName'] ?? '',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      )),
                                  Text(
                                      a['assistantEmail'] ?? '',
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 12,
                                      )),
                                  SizedBox(height: 4),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: isAccepted
                                          ? Colors.green.shade50
                                          : isTerminated
                                          ? Colors.red.shade50
                                          : Colors.orange.shade50,
                                      borderRadius:
                                      BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                        isAccepted
                                            ? "مفعّل ✅"
                                            : isTerminated
                                            ? "تم الإيقاف ❌"
                                            : "في الانتظار ⏳",
                                        style: TextStyle(
                                          color: isAccepted
                                              ? Colors.green
                                              : isTerminated
                                              ? Colors.red
                                              : Colors.orange,
                                          fontSize: 11,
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
                                  // Edit Permissions
                                  IconButton(
                                    onPressed: () =>
                                        _showEditPermissionsSheet(a),
                                    icon: Icon(
                                        Icons.edit_outlined,
                                        color: AppColors.blueColor,
                                        size: 20),
                                    tooltip: "تعديل الصلاحيات",
                                  ),
                                  // Remove
                                  IconButton(
                                    onPressed: () {
                                      DialogUtils.showDeleteConfirm(
                                        context: context,
                                        message:
                                        "هل تريد إيقاف صلاحيات "
                                            "${a['assistantName']}؟",
                                        onConfirm: () =>
                                            context.read<AssistantCubit>()
                                                .removeAssistant(a['id']),
                                      );
                                    },
                                    icon: Icon(
                                        Icons.person_off_outlined,
                                        color: Colors.red,
                                        size: 20),
                                    tooltip: "إيقاف الأسيستنت",
                                  ),
                                ],
                              ),
                          ],
                        ),

                        // Permissions Preview لو مقبول
                        if (isAccepted) ...[
                          SizedBox(height: 10),
                          Divider(height: 1),
                          SizedBox(height: 10),
                          Row(
                            children: [
                              _permBadge(
                                  "المواعيد",
                                  a['permissions']
                                  ['viewAppointments'] ?? false),
                              SizedBox(width: 6),
                              _permBadge(
                                  "إدارة المواعيد",
                                  a['permissions']
                                  ['manageAppointments'] ?? false),
                              SizedBox(width: 6),
                              _permBadge(
                                  "الانتظار",
                                  a['permissions']
                                  ['manageWaitingList'] ?? false),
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
          horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: value
            ? Colors.green.shade50 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(6),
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
              size: 10,
              color: value ? Colors.green : Colors.grey),
          SizedBox(width: 3),
          Text(label,
              style: TextStyle(
                fontSize: 10,
                color: value ? Colors.green : Colors.grey,
              )),
        ],
      ),
    );
  }
}