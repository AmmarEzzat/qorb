# Fix Real-time Data Crosstalk & Stale UI

Resolve architectural issues where real-time streams override each other's state and convert remaining static screens (like `VisitNotesScreen`) to real-time.

## User Review Required

> [!IMPORTANT]
> The fix involves refactoring Cubit states to be context-specific. This prevents the "Notifications" screen from overwriting the "Home" screen's data. I will also convert `VisitNotesScreen` to real-time so doctor notes appear instantly.

## Proposed Changes

### ViewModel & State Management

#### [MODIFY] [record_state.dart](file:///D:/projects/shafy/lib/features/view_model/record_state.dart)
- Separate states for `PatientRecords`, `PendingRecords`, and `DoctorRecords`.
- Separate `StreamSubscription` for each record type.

#### [MODIFY] [appointments_cupit.dart](file:///D:/projects/shafy/lib/features/appointments/view_model/appointments_cupit.dart)
- Separate states for `DoctorAppointments`, `AssistantAppointments`, and `PatientAppointments`.
- Separate `StreamSubscription` for each appointment type.
- Fix `createdAt` null-safety in `AppointmentModel`.

### UI Screens

#### [MODIFY] [visit_notes_screen.dart](file:///D:/projects/shafy/lib/Screens/HomeScreens/Doctor_Home/visit_notes_screen.dart)
- Convert `_loadNotes` to use a real-time Firestore stream (`snapshots()`).
- Remove manual `_loadNotes` call in `_addNote`.

#### [MODIFY] [patient_home_screen.dart](file:///D:/projects/shafy/lib/Screens/HomeScreens/Patient_Home/patient_home_screen.dart)
- Update `BlocBuilder` to listen for specific success states.
- Fix `withOpacity` warnings.

#### [MODIFY] [notification_screen.dart](file:///D:/projects/shafy/lib/Screens/notification/notification_screen.dart)
- Update `BlocBuilder` to listen for specific success states.

#### [MODIFY] [doctor_appointment_screen.dart](file:///D:/projects/shafy/lib/Screens/HomeScreens/Doctor_Home/doctor_appointment_screen.dart)
- Update `BlocBuilder` to listen for specific success states.

## Verification Plan

### Manual Verification
1.  **Crosstalk Test**: Open Home -> Open Notifications -> Return Home. Verify data remains correct.
2.  **Notes Test**: Open `VisitNotesScreen`, add a note, and verify it appears instantly without a loading spinner.
3.  **Crash Test**: Delete an appointment and verify no "Dismissible" crash occurs.

### Automated Tests
- `analyze_file` on all modified files to ensure zero errors/warnings.
