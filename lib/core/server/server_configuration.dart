import 'package:firebase_core/firebase_core.dart';
import 'package:shafy/core/server/collections.dart';
import 'package:shafy/firebase_options.dart';

/// Centralizes the app-level values that identify the current backend setup.
///
/// When the Firebase project changes, update its generated platform files and
/// the generated `firebase_options.dart` file. App code should use this
/// wrapper instead of referring to the generated options directly.
///
/// Collection names live in [AppCollections] so backend identifiers stay in
/// one readable place under `lib/core/server`.
abstract final class ServerConfiguration {
  static FirebaseOptions get firebaseOptions =>
      DefaultFirebaseOptions.currentPlatform;

  /// Firestore collection used for application user documents.
  static const String usersCollection = AppCollections.users;

  /// Firestore collection used for medical organizations.
  static const String organizationsCollection = AppCollections.organizations;

  /// Soft-deleted account archive (keeps deletion reason for audit / re-register).
  static const String deletedAccountsCollection =
      AppCollections.deletedAccounts;

  /// System configuration collection (plans, WhatsApp numbers, etc.).
  static const String systemConfigCollection = AppCollections.systemConfig;
}
