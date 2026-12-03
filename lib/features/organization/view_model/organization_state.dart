// lib/features/organization/view_model/organization_state.dart

import 'package:shafy/features/appointments/model/appointment_model.dart';
import 'package:shafy/features/organization/model/organization_model.dart';

abstract class OrganizationState {}

class OrganizationInitial extends OrganizationState {}

class OrganizationLoading extends OrganizationState {}

class OrganizationError extends OrganizationState {
  final String message;
  OrganizationError(this.message);
}

// تم إنشاء/تعديل شيء بنجاح (Generic success signal للأكشنز اللي مش بترجع Data)
class OrganizationActionSuccess extends OrganizationState {
  final String message;
  OrganizationActionSuccess([this.message = '']);
}

class OrganizationLoaded extends OrganizationState {
  final OrganizationModel organization;
  OrganizationLoaded(this.organization);
}

class BranchesLoaded extends OrganizationState {
  final List<BranchModel> branches;
  BranchesLoaded(this.branches);
}

class ClinicsLoaded extends OrganizationState {
  final List<ClinicModel> clinics;
  ClinicsLoaded(this.clinics);
}

class OrganizationInvitationsLoaded extends OrganizationState {
  final List<OrganizationInvitationModel> invitations;
  OrganizationInvitationsLoaded(this.invitations);
}

class DoctorAssignmentsLoaded extends OrganizationState {
  final List<DoctorClinicAssignmentModel> assignments;
  DoctorAssignmentsLoaded(this.assignments);
}

class OrganizationOverviewModel {
  final int branchesCount;
  final int clinicsCount;
  final int doctorsCount;
  final int pendingInvitationsCount;
  final int totalAppointmentsCount;
  final int todayAppointmentsCount;

  OrganizationOverviewModel({
    this.branchesCount = 0,
    this.clinicsCount = 0,
    this.doctorsCount = 0,
    this.pendingInvitationsCount = 0,
    this.totalAppointmentsCount = 0,
    this.todayAppointmentsCount = 0,
  });
}

class OrganizationOverviewLoaded extends OrganizationState {
  final OrganizationOverviewModel overview;
  OrganizationOverviewLoaded(this.overview);
}

class OrganizationRecentAppointmentsLoaded extends OrganizationState {
  final List<AppointmentModel> appointments;
  OrganizationRecentAppointmentsLoaded(this.appointments);
}

class OrganizationDoctorsLoaded extends OrganizationState {
  final List<DoctorClinicAssignmentModel> doctors;
  OrganizationDoctorsLoaded(this.doctors);
}

class OrganizationSentInvitationsLoaded extends OrganizationState {
  final List<OrganizationInvitationModel> invitations;
  OrganizationSentInvitationsLoaded(this.invitations);
}

class ClinicDoctorsLoaded extends OrganizationState {
  final List<DoctorClinicAssignmentModel> doctors;
  ClinicDoctorsLoaded(this.doctors);
}