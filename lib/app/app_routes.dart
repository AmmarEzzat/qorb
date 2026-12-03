import 'package:flutter/material.dart';
import 'package:shafy/Screens/diabetic_chart/diabetic_chart_screen.dart';
import 'package:shafy/Screens/diabetic_chart/diabetic_charts_screen.dart';
import 'package:shafy/Screens/diabetic_chart/diabetic_report_details_screen.dart';
import 'package:shafy/Screens/auth/account_deleted_screen.dart';
import 'package:shafy/Screens/auth/application_review_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/clinic_financial_dashboard_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_appointment_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_details_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_home_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_list_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/doctor_profile/doctor_profile_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/patient_record_list_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/search_patient_screen.dart';
import 'package:shafy/Screens/HomeScreens/Doctor_Home/visit_notes_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_home_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_profile/patient_appointment_screen.dart';
import 'package:shafy/Screens/HomeScreens/Patient_Home/patient_profile/patient_profile_screen.dart';
import 'package:shafy/Screens/Selected_Role/selected_role_screen.dart';
import 'package:shafy/Screens/SharedPrescriptions/SharedPrescriptionsScreen.dart';
import 'package:shafy/Screens/appointments/doctor_schedule_screen.dart';
import 'package:shafy/Screens/assistant/add_assistant_screen.dart';
import 'package:shafy/Screens/assistant/assistant_home_screen.dart';
import 'package:shafy/Screens/assistant/assistant_management_screen.dart';
import 'package:shafy/Screens/assistant/link_assistant_screen.dart';
import 'package:shafy/Screens/assistant/terminated_screen.dart';
import 'package:shafy/Screens/assistant/today_queue_screen.dart';
import 'package:shafy/Screens/complete_profile/complete_profile_screen.dart';
import 'package:shafy/Screens/family/manage_family_screen.dart';
import 'package:shafy/Screens/forget_password/forget_password_screen.dart';
import 'package:shafy/Screens/legal_screen.dart';
import 'package:shafy/Screens/medical_profile/doctor_view_patient_profile.dart';
import 'package:shafy/Screens/medical_profile/medical_profile_setup_screen.dart';
import 'package:shafy/Screens/medicine_reminders/medicine_reminder_screen.dart';
import 'package:shafy/Screens/notification/notification_screen.dart';
import 'package:shafy/Screens/onboarding/onboarding_screen.dart';
import 'package:shafy/Screens/organization/add_branch_screen.dart';
import 'package:shafy/Screens/organization/add_clinic_screen.dart';
import 'package:shafy/Screens/organization/browse_branches_screen.dart';
import 'package:shafy/Screens/organization/browse_clinic_doctors_screen.dart';
import 'package:shafy/Screens/organization/browse_clinics_screen.dart';
import 'package:shafy/Screens/organization/browse_organizations_screen.dart';
import 'package:shafy/Screens/organization/clinics_management_screen.dart';
import 'package:shafy/Screens/organization/doctor_organization_invitations_screen.dart';
import 'package:shafy/Screens/organization/invite_doctor_screen.dart';
import 'package:shafy/Screens/organization/organization_appointments_screen.dart';
import 'package:shafy/Screens/organization/organization_docrors_screen.dart';
import 'package:shafy/Screens/organization/organization_financial_dashboard_screen.dart';
import 'package:shafy/Screens/organization/organization_home_screen.dart';
import 'package:shafy/Screens/organization/organization_sent_invitations_screen.dart';
import 'package:shafy/Screens/organization/register_organization_screen.dart';
import 'package:shafy/Screens/prescriptions/prescriptionsscreen.dart';
import 'package:shafy/Screens/vital_signs/vital_signs_screen.dart';
import 'package:shafy/splash_screen/splash_screen.dart';
import 'package:shafy/features/auth/Register/register_screen.dart';
import 'package:shafy/features/auth/login/login_screen.dart';
import 'package:shafy/Screens/clinics/manage_clinics_screen.dart';
/// The application's named routes, kept separate from the app widget.
abstract final class AppRoutes {
  static final Map<String, WidgetBuilder> routes = {
    LoginScreen.route: (_) => LoginScreen(),
    RegisterScreen.route: (_) => RegisterScreen(),
    SelectedRoleScreen.route: (_) => SelectedRoleScreen(),
    ApplicationReviewScreen.route: (_) => const ApplicationReviewScreen(
          applicationStatus: 'pending',
          isApproved: false,
          isActive: true,
          rejectionReason: '',
          role: 'doctor',
        ),
    AccountDeletedScreen.route: (_) => const AccountDeletedScreen(
          deletionReason: '',
        ),
    DoctorHomeScreen.route: (_) => DoctorHomeScreen(),
    ClinicFinancialDashboardScreen.route: (_) => const ClinicFinancialDashboardScreen(),
    PatientHomeScreen.route: (_) => PatientHomeScreen(),
    AssistantHomeScreen.route: (_) => AssistantHomeScreen(),
    TerminatedScreen.route: (_) => TerminatedScreen(),
    CompleteProfileScreen.route: (_) => CompleteProfileScreen(),
    SearchPatientScreen.route: (_) => SearchPatientScreen(),
    ForgetPasswordScreen.route: (_) => ForgetPasswordScreen(),
    SplashScreen.route: (_) => const SplashScreen(navigateAfter: true),
    NotificationsScreen.route: (_) => NotificationsScreen(),
    PatientProfileScreen.route: (_) => PatientProfileScreen(),
    DoctorProfileScreen.route: (_) => DoctorProfileScreen(),
    DoctorScheduleScreen.route: (_) => DoctorScheduleScreen(),
    MedicalProfileSetupScreen.route: (_) => MedicalProfileSetupScreen(),
    DoctorViewPatientProfileScreen.route: (_) =>
        DoctorViewPatientProfileScreen(),
    ManageFamilyScreen.route: (_) => ManageFamilyScreen(),
    MedicineReminderScreen.route: (_) => MedicineReminderScreen(),
    DoctorAppointmentsScreen.route: (_) => DoctorAppointmentsScreen(),
    PatientAppointmentsScreen.route: (_) => PatientAppointmentsScreen(),
    DoctorsListScreen.route: (_) => DoctorsListScreen(),
    DoctorDetailsScreen.route: (_) => DoctorDetailsScreen(),
    LinkAssistantScreen.route: (_) => LinkAssistantScreen(),
    AssistantsManagementScreen.route: (_) => AssistantsManagementScreen(),
    AddAssistantScreen.route: (_) => AddAssistantScreen(),
    TodayQueueScreen.route: (_) => TodayQueueScreen(),
    OnboardingScreen.route: (_) => OnboardingScreen(),
    PrescriptionsScreen.route: (_) => PrescriptionsScreen(),
    VitalSignsScreen.route: (_) => VitalSignsScreen(),
    VisitNotesScreen.route: (_) => VisitNotesScreen(),
    // SharedPrescriptionsScreen.route: (_) => SharedPrescriptionsScreen(),
    PatientRecordsListScreen.route: (_) => PatientRecordsListScreen(),
    RegisterOrganizationScreen.route: (_) => RegisterOrganizationScreen(),
    OrganizationHomeScreen.route: (_) => OrganizationHomeScreen(),
    OrganizationFinancialDashboardScreen.route: (_) =>
        const OrganizationFinancialDashboardScreen(),
    DoctorOrganizationInvitationsScreen.route: (_) =>
        DoctorOrganizationInvitationsScreen(),
    AddBranchScreen.route: (_) => AddBranchScreen(),
    ClinicsManagementScreen.route: (_) => ClinicsManagementScreen(),
    AddClinicScreen.route: (_) => AddClinicScreen(),
    InviteDoctorScreen.route: (_) => InviteDoctorScreen(),
    OrganizationDoctorsScreen.route: (_) => OrganizationDoctorsScreen(),
    OrganizationSentInvitationsScreen.route: (_) =>
        OrganizationSentInvitationsScreen(),
    OrganizationAppointmentsScreen.route: (_) =>
        const OrganizationAppointmentsScreen(),
    BrowseOrganizationsScreen.route: (_) => BrowseOrganizationsScreen(),
    BrowseBranchesScreen.route: (_) => BrowseBranchesScreen(),
    BrowseClinicsScreen.route: (_) => BrowseClinicsScreen(),
    BrowseClinicDoctorsScreen.route: (_) => BrowseClinicDoctorsScreen(),
    DiabeticChartScreen.route: (_) => const DiabeticChartScreen(),
    DiabeticChartsScreen.route: (_) => const DiabeticChartsScreen(),
    DiabeticReportDetailsScreen.route: (_) => const DiabeticReportDetailsScreen(),
    ManageClinicsScreen.route: (_) => const ManageClinicsScreen(),
    LegalScreen.route: (_) => const LegalScreen(),
  };
}
