import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_home_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_home_screen.dart';
import 'package:shafy/Screens/Selected_Role/selected_role_screen.dart';
import 'package:shafy/Screens/assistant/assistant_home_screen.dart';
import 'package:shafy/Screens/assistant/terminated_screen.dart';
import 'package:shafy/Screens/auth/account_deleted_screen.dart';
import 'package:shafy/Screens/auth/application_review_screen.dart';
import 'package:shafy/Screens/complete_profile/complete_profile_screen.dart';
import 'package:shafy/Screens/organization/organization_home_screen.dart';
import 'package:shafy/Screens/organization/register_organization_screen.dart';
import 'package:shafy/core/server/access_evaluator.dart';
import 'package:shafy/core/server/collections.dart';
import 'package:shafy/core/server/server_configuration.dart';

class HomeDecider extends StatefulWidget {
  final String uid;

  const HomeDecider({required this.uid, super.key});

  @override
  State<HomeDecider> createState() => _HomeDeciderState();
}

class _HomeDeciderState extends State<HomeDecider> with WidgetsBindingObserver {
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _userStream;
  Timer? _periodicTimer;

  // stream المؤسسة بيتخزن هنا (مش بيتعمل جوه build) ومربوط بـ id المؤسسة
  String? _orgStreamId;
  Stream<DocumentSnapshot<Map<String, dynamic>>>? _orgStream;

  // يمنع تكرار الـ navigation مع كل rebuild (التايمر بيعمل rebuild كل دقيقة)
  String? _pendingRedirect;

  static const String _orgDoctorExpiredMsg =
      'انتهت فترة اشتراك المؤسسة الطبية التابع لها، يرجى تواصل إدارة المؤسسة للتجديد.';

  Stream<DocumentSnapshot<Map<String, dynamic>>> _createUserStream() {
    return FirebaseFirestore.instance
        .collection(ServerConfiguration.usersCollection)
        .doc(widget.uid)
        .snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> _orgStreamFor(String orgId) {
    if (_orgStream == null || _orgStreamId != orgId) {
      _orgStreamId = orgId;
      _orgStream = FirebaseFirestore.instance
          .collection(AppCollections.organizations)
          .doc(orgId)
          .snapshots();
    }
    return _orgStream!;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // فحص دوري كل دقيقة لضمان إعادة التقييم اللحظي وقت انتهاء الاشتراك
    _periodicTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });

    _userStream = _createUserStream();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // فور العودة من الـ Background أو فتح القفل، يتم إعادة الفحص فوراً
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _periodicTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(HomeDecider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) {
      _userStream = _createUserStream();
      _orgStream = null;
      _orgStreamId = null;
      _pendingRedirect = null;
    }
  }

  // ───────────────────────── Helpers ─────────────────────────

  Widget _loading() {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }

  Widget _message(String text) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(text, textAlign: TextAlign.center),
        ),
      ),
    );
  }

  Widget _errorWithRetry(String text) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(text, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => setState(() {}),
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Navigation مرة واحدة فقط لكل حالة، بدل ما يتكرر مع كل rebuild.
  Widget _redirectOnce(String key, void Function(BuildContext) navigate) {
    if (_pendingRedirect != key) {
      _pendingRedirect = key;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        navigate(context);
      });
    }
    return _loading();
  }

  Widget _reviewFromDecision(
    AccessDecision decision, {
    required String role,
    String? overrideRejectionReason,
    bool isOrgDoctor = false,
  }) {
    // الرفض والإيقاف أقوى من انتهاء الاشتراك: الحساب الموقوف أو المرفوض
    // مايتوجهش لشاشة "انتهى الاشتراك" حتى لو تاريخ اشتراكه عدّى.
    const reviewStatuses = {
      'pending', 'contacted', 'negotiating', 'awaitingDocuments',
    };
    final s = decision.applicationStatus;
    final String status;
    if (s == 'rejected') {
      status = 'rejected';
    } else if (s == 'suspended' ||
        (!decision.isActive && !reviewStatuses.contains(s))) {
      status = 'suspended';
    } else {
      status = decision.isExpired ? 'expired' : s;
    }

    return ApplicationReviewScreen(
      applicationStatus: status,
      isApproved: decision.isApproved,
      isActive: decision.isActive,
      rejectionReason: overrideRejectionReason ?? decision.rejectionReason,
      role: role,
      subscriptionEndDate: decision.subscriptionEndDate,
      isOrgDoctor: isOrgDoctor,
    );
  }

  /// بيستنى أول snapshot للمؤسسة قبل ما يقيّم (عشان orgData الفاضية ما تبانش
  /// "منتهي" لحظة). لو حصل خطأ قراءة أو المؤسسة مش موجودة بيتصرف زي الأول
  /// (بيقيّم على بيانات فاضية). ولو حصل خطأ، بنلغي الـ stream المخزّن عشان
  /// يتعمل واحد جديد في الـ rebuild الجاي (التايمر أو الرجوع للتطبيق).
  Widget _orgGate({
    required String orgId,
    required Widget Function(Map<String, dynamic> orgData) builder,
  }) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _orgStreamFor(orgId),
      builder: (context, orgSnap) {
        if (orgSnap.hasError) {
          _orgStreamId = null;
          return builder(const <String, dynamic>{});
        }
        if (!orgSnap.hasData) return _loading();
        if (!orgSnap.data!.exists) return builder(const <String, dynamic>{});
        return builder(orgSnap.data!.data() ?? <String, dynamic>{});
      },
    );
  }

  // ───────────────────────── Build ─────────────────────────

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _userStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          // نبدّل الـ stream الميت بواحد جديد، والزرار/التايمر يعيد البناء
          _userStream = _createUserStream();
          return _errorWithRetry('حدث خطأ في تحميل بيانات المستخدم');
        }

        if (!snapshot.hasData) return _loading();

        if (!snapshot.data!.exists) {
          return _message('بيانات المستخدم غير موجودة');
        }

        final data = snapshot.data!.data();
        if (data == null) {
          return _message('بيانات المستخدم غير موجودة');
        }

        final role = (data['role'] ?? '').toString().trim().toLowerCase();
        final profileCompleted = data['profileCompleted'] == true;
        final organizationId = (data['organizationId'] ?? '').toString().trim();
        final hasOrganization = organizationId.isNotEmpty;
        final email = (data['email'] ?? '').toString();

        // Soft-deleted account (any role)
        final deletedDecision = AccessEvaluator.evaluate(data: data);
        if (deletedDecision.gate == AccessGate.deleted) {
          return AccountDeletedScreen(
            deletionReason: deletedDecision.deletionReason ?? '',
            email: email,
          );
        }

        // المستخدم لسه محددش Role
        if (role.isEmpty) {
          return SelectedRoleScreen();
        }

        // Doctor / Patient profile incomplete
        if (!profileCompleted && (role == 'doctor' || role == 'patient')) {
          return _redirectOnce('complete_profile', (ctx) {
            Navigator.pushNamedAndRemoveUntil(
              ctx,
              CompleteProfileScreen.route,
                  (route) => false,
              arguments: role,
            );
          });
        }

        // Organization Admin بدون مؤسسة
        // if (role == 'organization_admin' && !hasOrganization) {
        //   return _redirectOnce('register_organization', (ctx) {
        //     Navigator.pushNamedAndRemoveUntil(
        //       ctx,
        //       RegisterOrganizationScreen.route,
        //           (route) => false,
        //     );
        //   });
        // }

        // عدّينا كل شروط التحويل، نصفّر الحارس
        _pendingRedirect = null;

        switch (role) {
          case 'doctor':
          // لو الدكتور ينتمي لمؤسسة، نفحص حالة اشتراك واعتماد المؤسسة الأم
          //   if (hasOrganization) {
          //     return _orgGate(
          //       orgId: organizationId,
          //       builder: (orgData) {
          //         final decision = AccessEvaluator.evaluate(data: orgData);
          //
          //         if (!decision.canAccessHome) {
          //           return _reviewFromDecision(
          //             decision,
          //             role: 'doctor',
          //             isOrgDoctor: true,
          //             overrideRejectionReason: decision.isExpired
          //                 ? _orgDoctorExpiredMsg
          //                 : decision.rejectionReason,
          //           );
          //         }
          //         return const DoctorHomeScreen();
          //       },
          //     );
          //   }

            final decision = AccessEvaluator.evaluate(data: data);
            if (!decision.canAccessHome) {
              return _reviewFromDecision(decision, role: 'doctor');
            }
            return const DoctorHomeScreen();

          case 'patient':
            return const PatientHomeScreen();

          case 'assistant':
            return const AssistantHomeScreen();

          case 'terminated':
            return const TerminatedScreen();

          case 'organization_admin':
            return _message('حسابات المؤسسات غير متاحة حالياً');
            // return _orgGate(
            //   orgId: organizationId,
            //   builder: (orgData) {
            //     final decision = AccessEvaluator.evaluateOrganization(
            //       orgData: orgData,
            //       adminUserData: data,
            //     );
            //
            //     if (!decision.canAccessHome) {
            //       return _reviewFromDecision(
            //         decision,
            //         role: 'organization_admin',
            //       );
            //     }
            //     return const OrganizationHomeScreen();
            //   },
            // );

          default:
            return SelectedRoleScreen();
        }
      },
    );
  }
}