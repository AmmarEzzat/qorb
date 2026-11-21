// lib/features/organization/view_model/organization_cubit.dart
//
// نفس أسلوب AuthCubit/AssistantCubit الموجودين في المشروع: Cubit بسيط
// بيتكلم مع Firestore مباشرة من غير طبقة Repository إضافية، وبيستخدم
// set(merge:true) بدل update() في أي كتابة ممكن تتعرض لـ race condition
// (نفس الدرس اللي طلعناه من باج AuthCubit).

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
  // عنصر واحد بس. ده أهم نقطة توفير قراءات على خطة Firebase المجانية
  // (Spark: 50K read / 20K write في اليوم).
  List<BranchModel> _cachedBranches = [];
  List<ClinicModel> _cachedClinics = [];

  // ━━━━━━━━━━━━━━━━━━━━━ المؤسسة نفسها ━━━━━━━━━━━━━━━━━━━━━

  // بتتنادى بعد ما مدير المؤسسة يعمل حساب (email/password) ويختار
  // role = 'organization_admin'. بتنشئ وثيقة المؤسسة وتربطها بحسابه.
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

      final orgRef = _db.collection(AppCollections.organizations).doc();
      final org = OrganizationModel(
        id: orgRef.id,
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

      // نربط حساب اليوزر بالمؤسسة اللي هو أنشأها + نأكد اكتمال بروفايله
      // الاشتراك يبقى غير مفعّل حتى تعتمد الإدارة الباقة من الداشبورد.
      await _db.collection(AppCollections.users).doc(uid).set({
        'role': 'organization_admin',
        'organizationId': orgRef.id,
        'phone': phone,
        'isApproved': false,
        'isActive': true,
        'subscriptionActive': false,
        'subscriptionEndDate': null,
        'applicationStatus': 'pending',
        'profileCompleted': true,
        'isDeleted': false,
      }, SetOptions(merge: true));

      myOrganization = org;
      emit(OrganizationLoaded(org));
    } catch (e) {
      emit(OrganizationError(e.toString()));
    }
  }

  // لو الـ organizationId متوفر بالفعل عندك (مثلاً من AuthCubit.currentUser
  // بعد ما تضيف الحقل ده لـ UserModel)، ابعته هنا مباشرة وهيوفر قراءة
  // كاملة لوثيقة اليوزر. لو مش متوفر، بيقرا من Firestore كـ fallback.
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
      emit(OrganizationError(e.toString()));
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

      // إضافة محلية بدل إعادة قراءة كل الفروع من Firestore تاني —
      // بتوفرلنا N قراءة (N = عدد الفروع الموجودين) في كل مرة نضيف فرع.
      _cachedBranches = [..._cachedBranches, branch];
      emit(OrganizationActionSuccess('تمت إضافة الفرع'));
      emit(BranchesLoaded(_cachedBranches));
    } catch (e) {
      emit(OrganizationError(e.toString()));
    }
  }

  // القراءة الفعلية من Firestore — بتتنادى مرة واحدة بس لما الشاشة
  // تفتح أول مرة، أو لما اليوزر يعمل Pull-to-refresh يدوي.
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
      emit(OrganizationError(e.toString()));
    }
  }

  // ━━━━━━━━━━━━━━━━━━━━━ العيادات ━━━━━━━━━━━━━━━━━━━━━

  Future<void> addClinic({
    required String organizationId,
    required String branchId,
    required String specialtyName,
    List<ClinicServiceModel> services = const []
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
      emit(OrganizationError(e.toString()));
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

      // تحديث الكاش المحلي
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
      emit(OrganizationError(e.toString()));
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
      emit(OrganizationError(e.toString()));
    }
  }

  // ━━━━━━━━━━━━━━━━━━━━━ دعوة دكتور للمؤسسة ━━━━━━━━━━━━━━━━━━━━━
  // ملحوظة: هذه collection مختلفة تمامًا عن "invitations" الموجودة
  // والخاصة بدعوات الأسيستنت — تسميتها هنا organizationInvitations
  // عمدًا لمنع أي تعارض.

  Future<void> inviteDoctor({
    required String organizationId,
    required String organizationName,
    required String branchId,
    required String branchName,
    required String clinicId,
    required String clinicName,
    required String targetEmail,
  }) async {
    emit(OrganizationLoading());
    try {
      final email = targetEmail.trim().toLowerCase();

      // 1. التحقق من وجود دعوة "معلقة" فقط
      // لو فيه دعوة مقبولة (accepted) قبل كدة، هنعتمد على فحص الـ Role تحت
      // عشان نعرف هو لسه شغال ولا اطرد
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

      // (اتشال البحث في users بالإيميل: الـ rules بتمنعه. الفحص بقى وقت قبول الدعوة:
      //  الحساب لازم يكون بدون دور أو terminated)

      // 3. إرسال الدعوة لو الشروط تحققت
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

      await _db.collection('organizationInvitations').add(invitation.toJson());
      emit(OrganizationActionSuccess('تم إرسال الدعوة للدكتور'));
    } catch (e) {
      emit(OrganizationError(e.toString()));
    }
  }

  // الدكتور بيشوف الدعوات المعلقة الخاصة بإيميل حسابه الحالي.
  // ابعت knownEmail من AuthCubit.currentUser.email لو متوفر عشان
  // توفر قراءة كاملة لوثيقة اليوزر (email أصلاً موجود في UserModel).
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
      emit(OrganizationError(e.toString()));
    }
  }

  // قبول الدعوة: بينشئ doctorClinicAssignment بالجدول والسعر اللي
  // الدكتور دخلهم، وكمان بيحط role:'doctor' + profileCompleted:true
  // على حساب اليوزر مباشرة — بنفس منطق AssistantCubit.acceptInvitation()
  // بالظبط، عشان حساب جديد لسه مختارش دور يقدر يقبل الدعوة ويدخل
  // على طول من غير ما يعلق في SelectedRoleScreen تاني.
  Future<void> acceptOrganizationInvitation({
    required String invitationId,
    required String specialization,
    required String licenseNumber,
    // تم إلغاء المعاملات الخاصة بالجدول والسعر لتوحيد النظام
  }) async {
    emit(OrganizationLoading());
    try {
      final uid = _auth.currentUser!.uid;
      final userDoc = await _db.collection('users').doc(uid).get();
      final doctorName = userDoc.data()?['name'] ?? '';

      final invDoc =
      await _db.collection('organizationInvitations').doc(invitationId).get();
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
        // حقول فارغة لأن المواعيد دلوقتي عالمية من ملف الدكتور
        workingDays: [],
        startTime: '',
        endTime: '',
        appointmentDuration: 30,
        consultationFee: 0,
        followUpFee: 0,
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
      emit(OrganizationError(e.toString()));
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
      emit(OrganizationError(e.toString()));
    }
  }

  // ━━━━━━━━━━━━━━━━━━━━━ ارتباطات الدكتور بالعيادات ━━━━━━━━━━━━━━━━━━━━━

  // كل العيادات (المؤسسية) اللي الدكتور شغال فيها — تستخدم لعرض
  // Tabs/Selector في شاشة الدكتور لو عنده أكتر من ارتباط.
  Future<void> getDoctorAssignments(String doctorId) async {
    emit(OrganizationLoading());
    try {
      final result = await _db
          .collection('doctorClinicAssignments')
          .where('doctorId', isEqualTo: doctorId)
          .where('status', isEqualTo: 'accepted')
          .get();

      final assignments = result.docs
          .map((d) =>
          DoctorClinicAssignmentModel.fromJson(d.data(), d.id))
          .toList();

      emit(DoctorAssignmentsLoaded(assignments));
    } catch (e) {
      emit(OrganizationError(e.toString()));
    }
  }

  // كل الدكاترة الشغالين في عيادة معينة — تستخدم في شاشة حجز المريض
  // لما يوصل لعيادة عن طريق التصفح الهرمي.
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
          .map((d) =>
          DoctorClinicAssignmentModel.fromJson(d.data(), d.id))
          .toList();

      emit(ClinicDoctorsLoaded(doctors));
    } catch (e) {
      emit(OrganizationError(e.toString()));
    }
  }

  // كل الدكاترة في المؤسسة كلها (عبر كل الفروع والعيادات) — عشان مدير
  // المؤسسة يقدر يشوفهم في مكان واحد من غير ما يفتح كل عيادة لوحدها.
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
      emit(OrganizationError(e.toString()));
    }
  }

  // كل الدعوات اللي المؤسسة بعتتها (معلقة/مقبولة/مرفوضة) — شفافية
  // كاملة لمدير المؤسسة على مين دعاه ومين رد.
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
      emit(OrganizationError(e.toString()));
    }
  }

  // سحب دعوة معلقة
  Future<void> cancelInvitation(String invitationId) async {
    try {
      await _db
          .collection('organizationInvitations')
          .doc(invitationId)
          .update({'status': 'terminated'});
      // بما إن الشاشة بتستخدم StreamBuilder، التحديث هيظهر فوراً
    } catch (e) {
      emit(OrganizationError(e.toString()));
    }
  }

  // ━━━━━━━━━━━━━━━━━━━━━ رؤية شاملة لمدير المؤسسة ━━━━━━━━━━━━━━━━━━━━━
  // مدير المؤسسة لازم يشوف كل حاجة (الدكاترة، الحجوزات) مش بس الفروع.

  Future<void> getOrganizationOverview(String organizationId) async {
    emit(OrganizationLoading());
    try {
      final today = DateTime.now().toString().substring(0, 10);

      final branchesCount = (await _db
          .collection('branches')
          .where('organizationId', isEqualTo: organizationId)
          .count()
          .get())
          .count;

      final clinicsCount = (await _db
          .collection('clinics')
          .where('organizationId', isEqualTo: organizationId)
          .count()
          .get())
          .count;

      final doctorsCount = (await _db
          .collection('doctorClinicAssignments')
          .where('organizationId', isEqualTo: organizationId)
          .where('status', isEqualTo: 'accepted')
          .count()
          .get())
          .count;

      final pendingInvitationsCount = (await _db
          .collection('organizationInvitations')
          .where('organizationId', isEqualTo: organizationId)
          .where('status', isEqualTo: 'pending')
          .count()
          .get())
          .count;

      // إحصائيات الحجوزات
      final totalAppointmentsCount = (await _db
          .collection('appointments')
          .where('organizationId', isEqualTo: organizationId)
          .count()
          .get())
          .count;

      final todayAppointmentsCount = (await _db
          .collection('appointments')
          .where('organizationId', isEqualTo: organizationId)
          .where('date', isEqualTo: today)
          .count()
          .get())
          .count;

      emit(OrganizationOverviewLoaded(OrganizationOverviewModel(
        branchesCount: branchesCount ?? 0,
        clinicsCount: clinicsCount ?? 0,
        doctorsCount: doctorsCount ?? 0,
        pendingInvitationsCount: pendingInvitationsCount ?? 0,
        totalAppointmentsCount: totalAppointmentsCount ?? 0,
        todayAppointmentsCount: todayAppointmentsCount ?? 0,
      )));
    } catch (e) {
      emit(OrganizationError(e.toString()));
    }
  }

  // جلب آخر النشاطات (الحجوزات الأخيرة)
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
          .toList();

      // ترتيب محلي حسب وقت الإنشاء (الأحدث أولاً)
      appointments.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      // نأخذ أول 10 فقط
      final limited = appointments.take(10).toList();

      emit(OrganizationRecentAppointmentsLoaded(limited));
    } catch (e) {
      // صامتة
    }
  }

  // ━━━━━━━━━━━━━━━━━━━━━ حذف/شيل دكتور، عيادة، فرع ━━━━━━━━━━━━━━━━━━━━━

  // شيل دكتور من عيادة معينة. لو دي آخر عيادة ليه في المؤسسة، حسابه
  // بالكامل يتحول لـ 'terminated' — بالظبط زي منطق شيل الأسيستنت.
  Future<void> removeDoctorFromOrganization({
    required String assignmentId,
    required String doctorId,
    required String organizationId,
  }) async {
    emit(OrganizationLoading());
    try {
      // 1. حذف الارتباط (أو تعطيله)
      await _db.collection('doctorClinicAssignments').doc(assignmentId).delete();

      // 2. فحص هل لسه فيه ارتباطات تانية للمؤسسة دي؟
      final remaining = await _db
          .collection('doctorClinicAssignments')
          .where('doctorId', isEqualTo: doctorId)
          .where('organizationId', isEqualTo: organizationId)
          .where('status', isEqualTo: 'accepted')
          .get();

      // 3. لو مفيش، حسابه يتحول لـ terminated
      if (remaining.docs.isEmpty) {
        await _db.collection('users').doc(doctorId).set({
          'role': 'terminated',
          'organizationId': FieldValue.delete(),
        }, SetOptions(merge: true));

        // 4. ← جديد: تحويل كل الدعوات السابقة لهذه المؤسسة لـ terminated
        // عشان السيستم يسمح بدعوته تاني في المستقبل
        final oldInvites = await _db
            .collection('organizationInvitations')
            .where('organizationId', isEqualTo: organizationId)
            .where('targetUid', isEqualTo: doctorId)
            .get();

        for (var doc in oldInvites.docs) {
          await doc.reference.update({'status': 'terminated'});
        }
      }

      emit(OrganizationActionSuccess('تمت إزالة الدكتور من العيادة بنجاح'));
    } catch (e) {
      emit(OrganizationError(e.toString()));
    }
  }

  // حذف عيادة: بيشيل أي دكتور مرتبط بيها الأول، وبعدين يمسح العيادة نفسها.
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
      emit(OrganizationError(e.toString()));
    }
  }

  // حذف فرع بالكامل: بيمسح كل عياداته قبل ما يمسح الفرع نفسه.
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
      emit(OrganizationError(e.toString()));
    }
  }
}