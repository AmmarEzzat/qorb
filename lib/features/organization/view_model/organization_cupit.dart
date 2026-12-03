// lib/features/organization/view_model/organization_cupit.dart
//
// Cubit بيتكلم مع Firestore مباشرة (نفس أسلوب AuthCubit / AssistantCubit).
// بيستخدم set(merge:true) في الكتابات اللي ممكن تتعرض لـ race condition.
//
// تعديلات النسخة دي:
//  1) createOrganization: كتابة users بقت محصورة في (organizationId, phone,
//     profileCompleted). كانت بتكتب subscriptionEndDate:null وحقول تانية،
//     والـ rules (U6) كانت بترفضها بـ permission-denied.
//  2) createOrganization بقت آمنة لو اتعادت: مبتعملش مؤسسة تانية لو الأولى اتعملت.
//  3) شروط الدكتور (السعر + أيام الشغل + المواعيد) بتتحدد من المؤسسة في الدعوة،
//     والـ assignment بيتعمل منها. الدكتور مش بيحدد حاجة منهم.
//  4) updateAssignmentTerms: المؤسسة تعدّل شروط دكتور بعد القبول.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/core/server/collections.dart';
import 'package:shafy/features/organization/model/organization_model.dart';
import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'organization_state.dart';

class OrganizationCubit extends Cubit<OrganizationState> {
  OrganizationCubit() : super(OrganizationInitial());

  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  OrganizationModel? myOrganization;

  // كاش محلي بسيط عشان مانعملش قراءة جديدة لكل القائمة كل مرة نضيف
  // عنصر واحد بس (توفير قراءات على خطة Spark).
  List<BranchModel> _cachedBranches = [];
  List<ClinicModel> _cachedClinics = [];

  // ━━━━━━━━━━━━━━━━━━━━━ المؤسسة نفسها ━━━━━━━━━━━━━━━━━━━━━

  /// بتتنادى بعد ما مدير المؤسسة يعمل حساب ويختار role = 'organization_admin'.
  /// بتنشئ وثيقة المؤسسة وتربطها بحسابه.
  Future<void> createOrganization({
    required String name,
    String? orgType,
    String? phone,
    String? address,
    String? responsiblePerson,
    int? estimatedDoctorsCount,
    String? verificationDocUrl,
  }) async {
    emit(OrganizationLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final userRef = _db.collection(AppCollections.users).doc(uid);

      // لو الطلب اتبعت قبل كده ووقف في النص (المؤسسة اتعملت والربط فشل)،
      // نكمل على نفس المؤسسة بدل ما نعمل واحدة تانية.
      final existing = await _db
          .collection(AppCollections.organizations)
          .where('adminUid', isEqualTo: uid)
          .limit(1)
          .get();

      late final String orgId;
      OrganizationModel? org;

      if (existing.docs.isNotEmpty) {
        final doc = existing.docs.first;
        orgId = doc.id;
        org = OrganizationModel.fromJson(doc.data(), doc.id);
      } else {
        final orgRef = _db.collection(AppCollections.organizations).doc();
        orgId = orgRef.id;
        org = OrganizationModel(
          id: orgId,
          name: name,
          adminUid: uid,
          createdAt: DateTime.now(),
          isApproved: false,
          isActive: true,
          subscriptionActive: false,
          applicationStatus: 'pending',
          orgType: orgType,
          phone: phone,
          address: address,
          responsiblePerson: responsiblePerson,
          estimatedDoctorsCount: estimatedDoctorsCount,
          verificationDocUrl: verificationDocUrl,
        );
        await orgRef.set({
          ...org.toJson(),
          'subscriptionActive': false,
          'subscriptionEndDate': null,
          'isDeleted': false,
        });
      }

      // ⚠️ بنكتب هنا الحقول التلاتة دي بس. أي حقل تاني (خصوصًا
      // subscriptionEndDate / isApproved / role) الـ rules بتعتبره تعديل محمي.
      // القيم الافتراضية (isApproved=false... إلخ) اتكتبت أصلًا وقت التسجيل.
      await userRef.set({
        'organizationId': orgId,
        'phone': phone,
        'profileCompleted': true,
      }, SetOptions(merge: true));

      myOrganization = org;
      emit(OrganizationLoaded(org));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  /// لو الـ organizationId متوفر بالفعل ابعته هنا وهيوفر قراءة وثيقة اليوزر.
  Future<void> getMyOrganization({String? knownOrganizationId}) async {
    emit(OrganizationLoading());
    try {
      String? orgId = knownOrganizationId;

      if (orgId == null) {
        final uid = _auth.currentUser!.uid;
        final userDoc = await _db.collection('users').doc(uid).get();
        orgId = userDoc.data()?['organizationId'];
      }

      if (orgId == null) {
        emit(OrganizationError('لا توجد مؤسسة مرتبطة بهذا الحساب'));
        return;
      }

      final orgDoc = await _db.collection('organizations').doc(orgId).get();
      if (!orgDoc.exists) {
        emit(OrganizationError('المؤسسة غير موجودة'));
        return;
      }

      final org = OrganizationModel.fromJson(orgDoc.data()!, orgDoc.id);
      myOrganization = org;
      emit(OrganizationLoaded(org));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  // ━━━━━━━━━━━━━━━━━━━━━ الفروع ━━━━━━━━━━━━━━━━━━━━━

  Future<void> addBranch({
    required String organizationId,
    required String name,
    required String address,
  }) async {
    emit(OrganizationLoading());
    try {
      final ref = _db.collection('branches').doc();
      final branch = BranchModel(
        id: ref.id,
        organizationId: organizationId,
        name: name,
        address: address,
        createdAt: DateTime.now(),
      );
      await ref.set(branch.toJson());

      _cachedBranches = [..._cachedBranches, branch];
      emit(OrganizationActionSuccess('تمت إضافة الفرع'));
      emit(BranchesLoaded(_cachedBranches));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  Future<void> getBranches(String organizationId) async {
    emit(OrganizationLoading());
    try {
      final result = await _db
          .collection('branches')
          .where('organizationId', isEqualTo: organizationId)
          .get();

      _cachedBranches =
          result.docs.map((d) => BranchModel.fromJson(d.data(), d.id)).toList();

      emit(BranchesLoaded(_cachedBranches));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  // ━━━━━━━━━━━━━━━━━━━━━ العيادات ━━━━━━━━━━━━━━━━━━━━━

  Future<void> addClinic({
    required String organizationId,
    required String branchId,
    required String specialtyName,
    List<ClinicServiceModel> services = const [],
  }) async {
    emit(OrganizationLoading());
    try {
      final ref = _db.collection('clinics').doc();
      final clinic = ClinicModel(
        id: ref.id,
        organizationId: organizationId,
        branchId: branchId,
        specialtyName: specialtyName,
        services: services,
        createdAt: DateTime.now(),
      );
      await ref.set(clinic.toJson());

      _cachedClinics = [..._cachedClinics, clinic];
      emit(OrganizationActionSuccess('تمت إضافة العيادة'));
      emit(ClinicsLoaded(_cachedClinics));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  Future<void> updateClinic({
    required String clinicId,
    required String specialtyName,
    required List<ClinicServiceModel> services,
  }) async {
    emit(OrganizationLoading());
    try {
      await _db.collection('clinics').doc(clinicId).update({
        'specialtyName': specialtyName,
        'services': services.map((s) => s.toJson()).toList(),
      });

      final index = _cachedClinics.indexWhere((c) => c.id == clinicId);
      if (index != -1) {
        final old = _cachedClinics[index];
        _cachedClinics[index] = ClinicModel(
          id: old.id,
          organizationId: old.organizationId,
          branchId: old.branchId,
          specialtyName: specialtyName,
          services: services,
          createdAt: old.createdAt,
        );
      }

      emit(OrganizationActionSuccess('تم تحديث بيانات العيادة بنجاح'));
      emit(ClinicsLoaded(_cachedClinics));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  Future<void> getClinics(String branchId) async {
    emit(OrganizationLoading());
    try {
      final result = await _db
          .collection('clinics')
          .where('branchId', isEqualTo: branchId)
          .get();

      _cachedClinics =
          result.docs.map((d) => ClinicModel.fromJson(d.data(), d.id)).toList();

      emit(ClinicsLoaded(_cachedClinics));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  // ━━━━━━━━━━━━━━━━━━━━━ دعوة دكتور للمؤسسة ━━━━━━━━━━━━━━━━━━━━━
  // collection مختلفة عن "invitations" (الخاصة بالأسيستنت) عمدًا.

  /// المؤسسة هي اللي بتحدد سعر الكشف وأيام الشغل والمواعيد. بتتخزن في الدعوة،
  /// ولما الدكتور يقبل بتتنسخ في الـ assignment بنفس القيم (الـ rules بتتأكد).
  Future<void> inviteDoctor({
    required String organizationId,
    required String organizationName,
    required String branchId,
    required String branchName,
    required String clinicId,
    required String clinicName,
    required String targetEmail,
    required double consultationFee,
    double followUpFee = 0,
    required List<String> workingDays, // ['SAT','MON',...]
    required String startTime, // 'HH:mm'
    required String endTime, // 'HH:mm'
    int appointmentDuration = 30,
  }) async {
    emit(OrganizationLoading());
    try {
      final email = targetEmail.trim().toLowerCase();

      final activeInvite = await _db
          .collection('organizationInvitations')
          .where('targetEmail', isEqualTo: email)
          .where('organizationId', isEqualTo: organizationId)
          .where('status', isEqualTo: 'pending')
          .get();

      if (activeInvite.docs.isNotEmpty) {
        emit(OrganizationError('هناك دعوة معلقة بالفعل لهذا البريد الإلكتروني.'));
        return;
      }

      final invitedBy = _auth.currentUser!.uid;

      final invitation = OrganizationInvitationModel(
        id: '',
        organizationId: organizationId,
        organizationName: organizationName,
        clinicId: clinicId,
        clinicName: clinicName,
        branchId: branchId,
        branchName: branchName,
        targetEmail: email,
        status: 'pending',
        invitedBy: invitedBy,
        createdAt: DateTime.now(),
      );

      await _db.collection('organizationInvitations').add({
        ...invitation.toJson(),
        'consultationFee': consultationFee,
        'followUpFee': followUpFee,
        'workingDays': workingDays,
        'startTime': startTime,
        'endTime': endTime,
        'appointmentDuration': appointmentDuration,
      });
      emit(OrganizationActionSuccess('تم إرسال الدعوة للدكتور'));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  Future<void> getMyPendingInvitations({String? knownEmail}) async {
    emit(OrganizationLoading());
    try {
      String email = (knownEmail ?? '').toLowerCase();

      if (email.isEmpty) {
        final uid = _auth.currentUser!.uid;
        final userDoc = await _db.collection('users').doc(uid).get();
        email = (userDoc.data()?['email'] ?? '').toString().toLowerCase();
      }

      final result = await _db
          .collection('organizationInvitations')
          .where('targetEmail', isEqualTo: email)
          .where('status', isEqualTo: 'pending')
          .get();

      final invitations = result.docs
          .map((d) => OrganizationInvitationModel.fromJson(d.data(), d.id))
          .toList();

      emit(OrganizationInvitationsLoaded(invitations));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  /// قبول الدعوة: بينشئ doctorClinicAssignment **بشروط المؤسسة** (السعر والأيام
  /// والمواعيد من الدعوة)، وبيحط role:'doctor' + organizationId على حساب الدكتور.
  Future<void> acceptOrganizationInvitation({
    required String invitationId,
    required String specialization,
    required String licenseNumber,
  }) async {
    emit(OrganizationLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final userDoc = await _db.collection('users').doc(uid).get();
      final doctorName = userDoc.data()?['name'] ?? '';

      final invDoc = await _db
          .collection('organizationInvitations')
          .doc(invitationId)
          .get();
      if (!invDoc.exists) {
        emit(OrganizationError('الدعوة غير موجودة'));
        return;
      }
      final inv = invDoc.data()!;

      final assignmentRef = _db.collection('doctorClinicAssignments').doc();
      final assignment = DoctorClinicAssignmentModel(
        id: assignmentRef.id,
        doctorId: uid,
        doctorName: doctorName,
        clinicId: inv['clinicId'],
        clinicName: inv['clinicName'],
        branchId: inv['branchId'],
        branchName: inv['branchName'],
        organizationId: inv['organizationId'],
        // شروط المؤسسة، منقولة من الدعوة زي ما هي (دعوات قديمة من غير شروط = فاضي)
        workingDays: List<String>.from(inv['workingDays'] ?? const []),
        startTime: (inv['startTime'] ?? '').toString(),
        endTime: (inv['endTime'] ?? '').toString(),
        appointmentDuration: (inv['appointmentDuration'] ?? 30) as int,
        consultationFee: ((inv['consultationFee'] ?? 0) as num).toDouble(),
        followUpFee: ((inv['followUpFee'] ?? 0) as num).toDouble(),
        status: 'accepted',
        isActive: true,
        createdAt: DateTime.now(),
      );
      await assignmentRef.set({
        ...assignment.toJson(),
        'orgInvitationId': invitationId,
      });

      await _db.collection('organizationInvitations').doc(invitationId).update({
        'status': 'accepted',
        'targetUid': uid,
      });

      await _db.collection('users').doc(uid).set({
        'role': 'doctor',
        'profileCompleted': true,
        'specialization': specialization,
        'licenseNumber': licenseNumber,
        'organizationId': inv['organizationId'],
        'orgInvitationId': invitationId,
        'listedInDoctorSearch': false,
      }, SetOptions(merge: true));

      emit(OrganizationActionSuccess('تم قبول الدعوة والانضمام للعيادة'));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  Future<void> declineOrganizationInvitation(String invitationId) async {
    try {
      await _db
          .collection('organizationInvitations')
          .doc(invitationId)
          .update({'status': 'declined'});
      await getMyPendingInvitations();
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  // ━━━━━━━━━━━━━━━━━━━━━ شروط الدكتور (تحددها المؤسسة) ━━━━━━━━━━━━━━━━━━━━━

  /// المؤسسة تعدّل سعر وأيام ومواعيد دكتور بعد القبول.
  /// الـ rules بتسمح بده لمدير المؤسسة بس (مش الدكتور).
  Future<void> updateAssignmentTerms({
    required String assignmentId,
    required double consultationFee,
    required double followUpFee,
    required List<String> workingDays,
    required String startTime,
    required String endTime,
    required int appointmentDuration,
  }) async {
    emit(OrganizationLoading());
    try {
      await _db.collection('doctorClinicAssignments').doc(assignmentId).update({
        'consultationFee': consultationFee,
        'followUpFee': followUpFee,
        'workingDays': workingDays,
        'startTime': startTime,
        'endTime': endTime,
        'appointmentDuration': appointmentDuration,
      });
      emit(OrganizationActionSuccess('تم تحديث شروط الدكتور'));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  // ━━━━━━━━━━━━━━━━━━━━━ ارتباطات الدكتور بالعيادات ━━━━━━━━━━━━━━━━━━━━━

  Future<void> getDoctorAssignments(String doctorId) async {
    emit(OrganizationLoading());
    try {
      final result = await _db
          .collection('doctorClinicAssignments')
          .where('doctorId', isEqualTo: doctorId)
          .where('status', isEqualTo: 'accepted')
          .get();

      final assignments = result.docs
          .map((d) => DoctorClinicAssignmentModel.fromJson(d.data(), d.id))
          .toList();

      emit(DoctorAssignmentsLoaded(assignments));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  Future<void> getDoctorsInClinic(String clinicId) async {
    emit(OrganizationLoading());
    try {
      final result = await _db
          .collection('doctorClinicAssignments')
          .where('clinicId', isEqualTo: clinicId)
          .where('status', isEqualTo: 'accepted')
          .where('isActive', isEqualTo: true)
          .get();

      final doctors = result.docs
          .map((d) => DoctorClinicAssignmentModel.fromJson(d.data(), d.id))
          .toList();

      emit(ClinicDoctorsLoaded(doctors));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  Future<void> getAllOrganizationDoctors(String organizationId) async {
    emit(OrganizationLoading());
    try {
      final result = await _db
          .collection('doctorClinicAssignments')
          .where('organizationId', isEqualTo: organizationId)
          .where('status', isEqualTo: 'accepted')
          .get();

      final doctors = result.docs
          .map((d) => DoctorClinicAssignmentModel.fromJson(d.data(), d.id))
          .toList();

      emit(OrganizationDoctorsLoaded(doctors));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  Future<void> getSentInvitations(String organizationId) async {
    emit(OrganizationLoading());
    try {
      final result = await _db
          .collection('organizationInvitations')
          .where('organizationId', isEqualTo: organizationId)
          .get();

      final invitations = result.docs
          .map((d) => OrganizationInvitationModel.fromJson(d.data(), d.id))
          .toList();

      emit(OrganizationSentInvitationsLoaded(invitations));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  Future<void> cancelInvitation(String invitationId) async {
    try {
      await _db
          .collection('organizationInvitations')
          .doc(invitationId)
          .update({'status': 'terminated'});
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  // ━━━━━━━━━━━━━━━━━━━━━ رؤية شاملة لمدير المؤسسة ━━━━━━━━━━━━━━━━━━━━━

  Future<void> getOrganizationOverview(String organizationId) async {
    emit(OrganizationLoading());
    try {
      final today = DateTime.now().toString().substring(0, 10);

      Future<int> count(Query<Map<String, dynamic>> q) async =>
          (await q.count().get()).count ?? 0;

      final apts = _db
          .collection('appointments')
          .where('organizationId', isEqualTo: organizationId);

      // الاستعلامات مستقلة، فبنشغلها مع بعض بدل ورا بعض
      final results = await Future.wait([
        count(_db
            .collection('branches')
            .where('organizationId', isEqualTo: organizationId)),
        count(_db
            .collection('clinics')
            .where('organizationId', isEqualTo: organizationId)),
        count(_db
            .collection('doctorClinicAssignments')
            .where('organizationId', isEqualTo: organizationId)
            .where('status', isEqualTo: 'accepted')),
        count(_db
            .collection('organizationInvitations')
            .where('organizationId', isEqualTo: organizationId)
            .where('status', isEqualTo: 'pending')),
        count(apts),
        count(apts.where('date', isEqualTo: today)),
      ]);

      emit(OrganizationOverviewLoaded(OrganizationOverviewModel(
        branchesCount: results[0],
        clinicsCount: results[1],
        doctorsCount: results[2],
        pendingInvitationsCount: results[3],
        totalAppointmentsCount: results[4],
        todayAppointmentsCount: results[5],
      )));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  Future<void> getRecentActivity(String organizationId) async {
    try {
      final result = await _db
          .collection('appointments')
          .where('organizationId', isEqualTo: organizationId)
          .limit(20)
          .get();

      final appointments = result.docs
          .map((d) => AppointmentModel.fromJson(d.data(), d.id))
          .where((a) => !a.hiddenFromOrg && a.status != 'cancelled')
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      emit(OrganizationRecentAppointmentsLoaded(appointments.take(10).toList()));
    } catch (_) {
      // صامتة: النشاط الأخير مش حرج
    }
  }

  // ━━━━━━━━━━━━━━━━━━━━━ حذف/شيل دكتور، عيادة، فرع ━━━━━━━━━━━━━━━━━━━━━

  Future<void> removeDoctorFromOrganization({
    required String assignmentId,
    required String doctorId,
    required String organizationId,
  }) async {
    emit(OrganizationLoading());
    try {
      await _db.collection('doctorClinicAssignments').doc(assignmentId).delete();

      final remaining = await _db
          .collection('doctorClinicAssignments')
          .where('doctorId', isEqualTo: doctorId)
          .where('organizationId', isEqualTo: organizationId)
          .where('status', isEqualTo: 'accepted')
          .get();

      if (remaining.docs.isEmpty) {
        await _db.collection('users').doc(doctorId).set({
          'role': 'terminated',
          'organizationId': FieldValue.delete(),
        }, SetOptions(merge: true));

        // نقفل الدعوات القديمة عشان نقدر ندعوه تاني بعدين
        final oldInvites = await _db
            .collection('organizationInvitations')
            .where('organizationId', isEqualTo: organizationId)
            .where('targetUid', isEqualTo: doctorId)
            .get();

        for (final doc in oldInvites.docs) {
          await doc.reference.update({'status': 'terminated'});
        }
      }

      emit(OrganizationActionSuccess('تمت إزالة الدكتور من العيادة بنجاح'));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  Future<void> deleteClinic(String clinicId) async {
    emit(OrganizationLoading());
    try {
      final assignments = await _db
          .collection('doctorClinicAssignments')
          .where('clinicId', isEqualTo: clinicId)
          .get();

      for (final a in assignments.docs) {
        final data = a.data();
        await removeDoctorFromOrganization(
          assignmentId: a.id,
          doctorId: data['doctorId'],
          organizationId: data['organizationId'],
        );
      }

      await _db.collection('clinics').doc(clinicId).delete();
      emit(OrganizationActionSuccess('تم حذف العيادة بنجاح'));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  Future<void> deleteBranch(String branchId) async {
    emit(OrganizationLoading());
    try {
      final clinics = await _db
          .collection('clinics')
          .where('branchId', isEqualTo: branchId)
          .get();

      for (final c in clinics.docs) {
        await deleteClinic(c.id);
      }

      await _db.collection('branches').doc(branchId).delete();
      emit(OrganizationActionSuccess('تم حذف الفرع بجميع محتوياته'));
    } catch (e) {
      emit(OrganizationError(_friendly(e)));
    }
  }

  // ━━━━━━━━━━━━━━━━━━━━━ helpers ━━━━━━━━━━━━━━━━━━━━━

  /// رسالة خطأ مفهومة بدل نص الاستثناء الخام.
  String _friendly(Object e) {
    final s = e.toString();
    if (s.contains('permission-denied')) {
      return 'مش مسموح بتنفيذ العملية دي (permission-denied). '
          'لو بتكرر، ابعت الرسالة دي للدعم الفني.';
    }
    if (s.contains('network') || s.contains('unavailable')) {
      return 'مشكلة في الاتصال، تأكد من الإنترنت وحاول تاني.';
    }
    return s;
  }
}