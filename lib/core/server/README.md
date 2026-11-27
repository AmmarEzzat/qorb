# Server integration boundary

This folder groups application-level backend configuration and startup code.

## Firebase migration checklist

When moving to a different Firebase project or another backend provider, review
these locations first:

- `server_configuration.dart`: application-facing Firebase options and shared
  collection identifiers.
- `firebase_startup.dart`: Firebase initialization, Firestore persistence, and
  notification startup flow.
- `firebase_options.dart`: generated Firebase options for each platform.
- Android and iOS Firebase configuration files: platform-generated files that
  must match the target Firebase project.

Do not rename Firestore collection names or document fields during a migration
without a data migration plan. Existing app behavior depends on those values.
