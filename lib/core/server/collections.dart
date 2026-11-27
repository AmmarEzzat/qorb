/// Central list of Firestore collection / document IDs used by the app.
///
/// Keep all backend collection names here so switching providers or renaming
/// collections only requires updating this file (and the matching repositories).
abstract final class AppCollections {
  static const String users = 'users';
  static const String organizations = 'organizations';
  static const String branches = 'branches';
  static const String clinics = 'clinics';
  static const String appointments = 'appointments';
  static const String doctors = 'doctors';
  static const String queue = 'queue';
  static const String sharedPrescriptions = 'shared_prescriptions';
  static const String organizationInvitations = 'organizationInvitations';
  static const String doctorClinicAssignments = 'doctorClinicAssignments';
  static const String medicalProfiles = 'medical_profiles';
  static const String systemConfig = 'system_config';
  static const String deletedAccounts = 'deleted_accounts';
  static const String doctorClinics = 'doctorClinics';
  /// Document id under [systemConfig] that stores subscription plan options.
  static const String subscriptionsPlansDoc = 'subscriptions_plans';
}
