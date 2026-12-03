import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @loggingin.
  ///
  /// In en, this message translates to:
  /// **'Logging in...'**
  String get loggingin;

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'qorb'**
  String get appName;

  /// No description provided for @welcomeback.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get welcomeback;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @dontHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get dontHaveAccount;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullName;

  /// No description provided for @forgetPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgetPassword;

  /// No description provided for @forgetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get forgetPasswordTitle;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get sendResetLink;

  /// No description provided for @resetLinkSent.
  ///
  /// In en, this message translates to:
  /// **'Reset link sent!'**
  String get resetLinkSent;

  /// No description provided for @createaccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createaccount;

  /// No description provided for @registernow.
  ///
  /// In en, this message translates to:
  /// **'Register Now'**
  String get registernow;

  /// No description provided for @pleaseenteryouremailaddress.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email address'**
  String get pleaseenteryouremailaddress;

  /// No description provided for @tooMuchWaitABitAndTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Too much, wait a bit and try again'**
  String get tooMuchWaitABitAndTryAgain;

  /// No description provided for @alert.
  ///
  /// In en, this message translates to:
  /// **'alert'**
  String get alert;

  /// No description provided for @anErrorOccurred.
  ///
  /// In en, this message translates to:
  /// **'An error occurred'**
  String get anErrorOccurred;

  /// No description provided for @anErrorOccurredPleaseTryAgain.
  ///
  /// In en, this message translates to:
  /// **'An error occurred, please try again'**
  String get anErrorOccurredPleaseTryAgain;

  /// No description provided for @enterEmailResetMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we\'ll send you a link to reset your password.'**
  String get enterEmailResetMessage;

  /// No description provided for @doctor.
  ///
  /// In en, this message translates to:
  /// **'Doctor'**
  String get doctor;

  /// No description provided for @patient.
  ///
  /// In en, this message translates to:
  /// **'Patient'**
  String get patient;

  /// No description provided for @assistant.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get assistant;

  /// No description provided for @selectRole.
  ///
  /// In en, this message translates to:
  /// **'Select Your Role'**
  String get selectRole;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @summary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get summary;

  /// No description provided for @clinic.
  ///
  /// In en, this message translates to:
  /// **'Clinic'**
  String get clinic;

  /// No description provided for @appointments.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get appointments;

  /// No description provided for @prescriptions.
  ///
  /// In en, this message translates to:
  /// **'Prescriptions'**
  String get prescriptions;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @myAppointments.
  ///
  /// In en, this message translates to:
  /// **'My Appointments'**
  String get myAppointments;

  /// No description provided for @bookAppointment.
  ///
  /// In en, this message translates to:
  /// **'Book Appointment'**
  String get bookAppointment;

  /// No description provided for @newAppointment.
  ///
  /// In en, this message translates to:
  /// **'New Appointment'**
  String get newAppointment;

  /// No description provided for @confirmAppointment.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirmAppointment;

  /// No description provided for @cancelAppointment.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelAppointment;

  /// No description provided for @completeAppointment.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get completeAppointment;

  /// No description provided for @appointmentDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get appointmentDate;

  /// No description provided for @appointmentTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get appointmentTime;

  /// No description provided for @appointmentStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get appointmentStatus;

  /// No description provided for @pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// No description provided for @confirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get confirmed;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// No description provided for @noAppointments.
  ///
  /// In en, this message translates to:
  /// **'No appointments found'**
  String get noAppointments;

  /// No description provided for @bookNewAppointment.
  ///
  /// In en, this message translates to:
  /// **'Book a new appointment'**
  String get bookNewAppointment;

  /// No description provided for @writePrescription.
  ///
  /// In en, this message translates to:
  /// **'Write Prescription'**
  String get writePrescription;

  /// No description provided for @diagnosis.
  ///
  /// In en, this message translates to:
  /// **'Diagnosis'**
  String get diagnosis;

  /// No description provided for @medicines.
  ///
  /// In en, this message translates to:
  /// **'Medications'**
  String get medicines;

  /// No description provided for @medicineName.
  ///
  /// In en, this message translates to:
  /// **'Medicine Name'**
  String get medicineName;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @dose.
  ///
  /// In en, this message translates to:
  /// **'Dose'**
  String get dose;

  /// No description provided for @howoften.
  ///
  /// In en, this message translates to:
  /// **'How Often'**
  String get howoften;

  /// No description provided for @searchPatientsbyUserName.
  ///
  /// In en, this message translates to:
  /// **'Search Patients by User Name...'**
  String get searchPatientsbyUserName;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @addMedicine.
  ///
  /// In en, this message translates to:
  /// **'Add Medicine'**
  String get addMedicine;

  /// No description provided for @sendPrescription.
  ///
  /// In en, this message translates to:
  /// **'Send Prescription'**
  String get sendPrescription;

  /// No description provided for @prescriptionSent.
  ///
  /// In en, this message translates to:
  /// **'Prescription sent successfully'**
  String get prescriptionSent;

  /// No description provided for @noPrescriptions.
  ///
  /// In en, this message translates to:
  /// **'No prescriptions found'**
  String get noPrescriptions;

  /// No description provided for @acceptPrescription.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get acceptPrescription;

  /// No description provided for @rejectPrescription.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get rejectPrescription;

  /// No description provided for @view.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

  /// No description provided for @viewallprescriptions.
  ///
  /// In en, this message translates to:
  /// **'View all prescriptions'**
  String get viewallprescriptions;

  /// No description provided for @xrayimageuploaded.
  ///
  /// In en, this message translates to:
  /// **'✅ X-ray image uploaded'**
  String get xrayimageuploaded;

  /// No description provided for @theuploadfailedpleasetryagain.
  ///
  /// In en, this message translates to:
  /// **'The upload failed, please try again.'**
  String get theuploadfailedpleasetryagain;

  /// No description provided for @deletefile.
  ///
  /// In en, this message translates to:
  /// **'Delete file'**
  String get deletefile;

  /// No description provided for @areyousureyouwanttodeletethisfile.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this file?'**
  String get areyousureyouwanttodeletethisfile;

  /// No description provided for @thefilewasdeleted.
  ///
  /// In en, this message translates to:
  /// **'✅ The file was deleted'**
  String get thefilewasdeleted;

  /// No description provided for @woundcareinstructions.
  ///
  /// In en, this message translates to:
  /// **'Wound care instructions 🩹'**
  String get woundcareinstructions;

  /// No description provided for @changingthebandage.
  ///
  /// In en, this message translates to:
  /// **'Changing the bandage'**
  String get changingthebandage;

  /// No description provided for @deletionfailed.
  ///
  /// In en, this message translates to:
  /// **'❌ Deletion failed'**
  String get deletionfailed;

  /// No description provided for @requiredtests.
  ///
  /// In en, this message translates to:
  /// **'Required tests 🧪'**
  String get requiredtests;

  /// No description provided for @uploadtheanalysisresult.
  ///
  /// In en, this message translates to:
  /// **'Upload the analysis result'**
  String get uploadtheanalysisresult;

  /// No description provided for @uploadedresults.
  ///
  /// In en, this message translates to:
  /// **'Uploaded results:'**
  String get uploadedresults;

  /// No description provided for @uploadtheXrayimage.
  ///
  /// In en, this message translates to:
  /// **'Upload the X-ray image'**
  String get uploadtheXrayimage;

  /// No description provided for @liftingrays.
  ///
  /// In en, this message translates to:
  /// **'Lifting rays:'**
  String get liftingrays;

  /// No description provided for @xraysrequired.
  ///
  /// In en, this message translates to:
  /// **'X-rays required 📡'**
  String get xraysrequired;

  /// No description provided for @openinexternalbrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in external browser'**
  String get openinexternalbrowser;

  /// No description provided for @nodataavailable.
  ///
  /// In en, this message translates to:
  /// **'No data available'**
  String get nodataavailable;

  /// No description provided for @theimagecouldnotbedisplayedThefilemaybecorruptedorunsupported.
  ///
  /// In en, this message translates to:
  /// **'The image could not be displayed. The file may be corrupted or unsupported.'**
  String get theimagecouldnotbedisplayedThefilemaybecorruptedorunsupported;

  /// No description provided for @thefilecouldnotberead.
  ///
  /// In en, this message translates to:
  /// **'The file could not be read.'**
  String get thefilecouldnotberead;

  /// No description provided for @theanalysisresulthasbeenuploaded.
  ///
  /// In en, this message translates to:
  /// **'✅ The analysis result has been uploaded'**
  String get theanalysisresulthasbeenuploaded;

  /// No description provided for @searchDoctor.
  ///
  /// In en, this message translates to:
  /// **'Search for a doctor'**
  String get searchDoctor;

  /// No description provided for @searchPatient.
  ///
  /// In en, this message translates to:
  /// **'Search for a patient'**
  String get searchPatient;

  /// No description provided for @specialization.
  ///
  /// In en, this message translates to:
  /// **'Specialization'**
  String get specialization;

  /// No description provided for @clinicAddress.
  ///
  /// In en, this message translates to:
  /// **'Clinic Address'**
  String get clinicAddress;

  /// No description provided for @consultationPrice.
  ///
  /// In en, this message translates to:
  /// **'Consultation Price'**
  String get consultationPrice;

  /// No description provided for @egp.
  ///
  /// In en, this message translates to:
  /// **'EGP'**
  String get egp;

  /// No description provided for @rating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get rating;

  /// No description provided for @noRating.
  ///
  /// In en, this message translates to:
  /// **'No ratings yet'**
  String get noRating;

  /// No description provided for @rateDoctor.
  ///
  /// In en, this message translates to:
  /// **'Rate Doctor'**
  String get rateDoctor;

  /// No description provided for @ratingSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Rating submitted'**
  String get ratingSubmitted;

  /// No description provided for @medicalProfile.
  ///
  /// In en, this message translates to:
  /// **'Medical Profile'**
  String get medicalProfile;

  /// No description provided for @bloodType.
  ///
  /// In en, this message translates to:
  /// **'Blood Type'**
  String get bloodType;

  /// No description provided for @height.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get height;

  /// No description provided for @weight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get weight;

  /// No description provided for @gender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get gender;

  /// No description provided for @male.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get male;

  /// No description provided for @female.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get female;

  /// No description provided for @emergencyPhone.
  ///
  /// In en, this message translates to:
  /// **'Emergency Phone'**
  String get emergencyPhone;

  /// No description provided for @chronicDiseases.
  ///
  /// In en, this message translates to:
  /// **'Chronic Diseases'**
  String get chronicDiseases;

  /// No description provided for @drugAllergies.
  ///
  /// In en, this message translates to:
  /// **'Drug Allergies'**
  String get drugAllergies;

  /// No description provided for @surgeries.
  ///
  /// In en, this message translates to:
  /// **'Surgeries'**
  String get surgeries;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @dateofBirth.
  ///
  /// In en, this message translates to:
  /// **'Date of Birth'**
  String get dateofBirth;

  /// No description provided for @medicalRecord.
  ///
  /// In en, this message translates to:
  /// **'Medical Record'**
  String get medicalRecord;

  /// No description provided for @permanentMeds.
  ///
  /// In en, this message translates to:
  /// **'Permanent Medications'**
  String get permanentMeds;

  /// No description provided for @enteryourfullname.
  ///
  /// In en, this message translates to:
  /// **'Enter your full name'**
  String get enteryourfullname;

  /// No description provided for @enteryourpassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get enteryourpassword;

  /// No description provided for @accountcreationisunderway.
  ///
  /// In en, this message translates to:
  /// **'Account creation is underway...'**
  String get accountcreationisunderway;

  /// No description provided for @pleaseenterallthedata.
  ///
  /// In en, this message translates to:
  /// **'Please enter all the data'**
  String get pleaseenterallthedata;

  /// No description provided for @datasavinginprogress.
  ///
  /// In en, this message translates to:
  /// **'Data saving in progress'**
  String get datasavinginprogress;

  /// No description provided for @completeyourdetails.
  ///
  /// In en, this message translates to:
  /// **'Complete your details'**
  String get completeyourdetails;

  /// No description provided for @chooseamedicalspecialty.
  ///
  /// In en, this message translates to:
  /// **' Choose a medical specialty'**
  String get chooseamedicalspecialty;

  /// No description provided for @licenseNumber.
  ///
  /// In en, this message translates to:
  /// **'License Number'**
  String get licenseNumber;

  /// No description provided for @familyMembers.
  ///
  /// In en, this message translates to:
  /// **'Family Members'**
  String get familyMembers;

  /// No description provided for @addFamilyMember.
  ///
  /// In en, this message translates to:
  /// **'Add Member'**
  String get addFamilyMember;

  /// No description provided for @relation.
  ///
  /// In en, this message translates to:
  /// **'Relation'**
  String get relation;

  /// No description provided for @medicineReminders.
  ///
  /// In en, this message translates to:
  /// **'Medicine Reminders'**
  String get medicineReminders;

  /// No description provided for @addReminder.
  ///
  /// In en, this message translates to:
  /// **'Add Reminder'**
  String get addReminder;

  /// No description provided for @reminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder Time'**
  String get reminderTime;

  /// No description provided for @markTaken.
  ///
  /// In en, this message translates to:
  /// **'Mark as Taken'**
  String get markTaken;

  /// No description provided for @taken.
  ///
  /// In en, this message translates to:
  /// **'Taken'**
  String get taken;

  /// No description provided for @todayMedicines.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Medicines 💊'**
  String get todayMedicines;

  /// No description provided for @waitingList.
  ///
  /// In en, this message translates to:
  /// **'Waiting List'**
  String get waitingList;

  /// No description provided for @addPatient.
  ///
  /// In en, this message translates to:
  /// **'Add Patient'**
  String get addPatient;

  /// No description provided for @waiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get waiting;

  /// No description provided for @inConsultation.
  ///
  /// In en, this message translates to:
  /// **'In Consultation'**
  String get inConsultation;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @absent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get absent;

  /// No description provided for @startConsultation.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startConsultation;

  /// No description provided for @endConsultation.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get endConsultation;

  /// No description provided for @allreminders.
  ///
  /// In en, this message translates to:
  /// **'All reminders'**
  String get allreminders;

  /// No description provided for @therearenomedicinestoday.
  ///
  /// In en, this message translates to:
  /// **'There are no medicines today'**
  String get therearenomedicinestoday;

  /// No description provided for @myAssistants.
  ///
  /// In en, this message translates to:
  /// **'My Assistants'**
  String get myAssistants;

  /// No description provided for @addAssistant.
  ///
  /// In en, this message translates to:
  /// **'Add Assistant'**
  String get addAssistant;

  /// No description provided for @assistantName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get assistantName;

  /// No description provided for @assistantEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get assistantEmail;

  /// No description provided for @assistantPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get assistantPhone;

  /// No description provided for @permissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get permissions;

  /// No description provided for @viewAppointments.
  ///
  /// In en, this message translates to:
  /// **'View Appointments'**
  String get viewAppointments;

  /// No description provided for @manageAppointments.
  ///
  /// In en, this message translates to:
  /// **'Manage Appointments'**
  String get manageAppointments;

  /// No description provided for @manageWaitingList.
  ///
  /// In en, this message translates to:
  /// **'Manage Waiting List'**
  String get manageWaitingList;

  /// No description provided for @terminatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your access has been revoked'**
  String get terminatedMessage;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @startNow.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get startNow;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @success.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get success;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// No description provided for @day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get day;

  /// No description provided for @visits.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get visits;

  /// No description provided for @dosageschedule.
  ///
  /// In en, this message translates to:
  /// **'Dosage schedule:'**
  String get dosageschedule;

  /// No description provided for @designateddays.
  ///
  /// In en, this message translates to:
  /// **'Designated days'**
  String get designateddays;

  /// No description provided for @setreminderdates.
  ///
  /// In en, this message translates to:
  /// **'Set reminder dates'**
  String get setreminderdates;

  /// No description provided for @prescription.
  ///
  /// In en, this message translates to:
  /// **'Prescription'**
  String get prescription;

  /// No description provided for @welldoneYoucompletedyourgoalfortoday.
  ///
  /// In en, this message translates to:
  /// **'Well done! You completed your goal for today 🎉'**
  String get welldoneYoucompletedyourgoalfortoday;

  /// No description provided for @thisrecipeiswrittenfor.
  ///
  /// In en, this message translates to:
  /// **'This Recipe is written for'**
  String get thisrecipeiswrittenfor;

  /// No description provided for @doctorsNotes.
  ///
  /// In en, this message translates to:
  /// **'Doctor\'s Notes'**
  String get doctorsNotes;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get viewAll;

  /// No description provided for @swipeToDelete.
  ///
  /// In en, this message translates to:
  /// **'Swipe to delete'**
  String get swipeToDelete;

  /// No description provided for @recordInformation.
  ///
  /// In en, this message translates to:
  /// **'Record Information'**
  String get recordInformation;

  /// No description provided for @noInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get noInternet;

  /// No description provided for @somethingWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get somethingWrong;

  /// No description provided for @fillAllFields.
  ///
  /// In en, this message translates to:
  /// **'Please fill all fields'**
  String get fillAllFields;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordMismatch;

  /// No description provided for @emailNotFound.
  ///
  /// In en, this message translates to:
  /// **'Email not found in qorb'**
  String get emailNotFound;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Invalid email'**
  String get invalidEmail;

  /// No description provided for @onboarding1Title.
  ///
  /// In en, this message translates to:
  /// **'Book Your Doctor with Ease'**
  String get onboarding1Title;

  /// No description provided for @onboarding1Desc.
  ///
  /// In en, this message translates to:
  /// **'Browse top specialists, view available slots and consultation fees, and book in seconds.'**
  String get onboarding1Desc;

  /// No description provided for @onboarding2Title.
  ///
  /// In en, this message translates to:
  /// **'Prescriptions & Medical Records'**
  String get onboarding2Title;

  /// No description provided for @onboarding2Desc.
  ///
  /// In en, this message translates to:
  /// **'Your digital prescriptions, lab tests, and X-rays are permanently secured on your phone.'**
  String get onboarding2Desc;

  /// No description provided for @onboarding3Title.
  ///
  /// In en, this message translates to:
  /// **'Complete Family Healthcare'**
  String get onboarding3Title;

  /// No description provided for @onboarding3Desc.
  ///
  /// In en, this message translates to:
  /// **'Manage family members, set smart pill reminders, and stay on top of your health.'**
  String get onboarding3Desc;

  /// No description provided for @onboardingTagline.
  ///
  /// In en, this message translates to:
  /// **'Smart Healthcare Platform'**
  String get onboardingTagline;

  /// No description provided for @onboarding1Tag1.
  ///
  /// In en, this message translates to:
  /// **'⚡ Instant Booking'**
  String get onboarding1Tag1;

  /// No description provided for @onboarding1Tag2.
  ///
  /// In en, this message translates to:
  /// **'👨‍⚕️ Verified Doctors'**
  String get onboarding1Tag2;

  /// No description provided for @onboarding1Tag3.
  ///
  /// In en, this message translates to:
  /// **'⭐ Real Reviews'**
  String get onboarding1Tag3;

  /// No description provided for @onboarding2Tag1.
  ///
  /// In en, this message translates to:
  /// **'📋 E-Prescriptions'**
  String get onboarding2Tag1;

  /// No description provided for @onboarding2Tag2.
  ///
  /// In en, this message translates to:
  /// **'📁 Full Health History'**
  String get onboarding2Tag2;

  /// No description provided for @onboarding2Tag3.
  ///
  /// In en, this message translates to:
  /// **'🔒 Safe & Cloud Saved'**
  String get onboarding2Tag3;

  /// No description provided for @onboarding3Tag1.
  ///
  /// In en, this message translates to:
  /// **'⏰ Pill Reminders'**
  String get onboarding3Tag1;

  /// No description provided for @onboarding3Tag2.
  ///
  /// In en, this message translates to:
  /// **'👨‍👩‍👧‍👦 Family Accounts'**
  String get onboarding3Tag2;

  /// No description provided for @onboarding3Tag3.
  ///
  /// In en, this message translates to:
  /// **'💚 Continuous Care'**
  String get onboarding3Tag3;

  /// No description provided for @yourHealthOurPriority.
  ///
  /// In en, this message translates to:
  /// **'Your Health, Our Priority'**
  String get yourHealthOurPriority;

  /// No description provided for @browseqorbdoctorsandbookanappointment.
  ///
  /// In en, this message translates to:
  /// **'Browse qorb doctors and book an appointment'**
  String get browseqorbdoctorsandbookanappointment;

  /// No description provided for @latestprescriptions.
  ///
  /// In en, this message translates to:
  /// **'Latest prescriptions 📋'**
  String get latestprescriptions;

  /// No description provided for @doyouwanttodeletethisprescription.
  ///
  /// In en, this message translates to:
  /// **'Do you want to delete this prescription?'**
  String get doyouwanttodeletethisprescription;

  /// No description provided for @waterReminder.
  ///
  /// In en, this message translates to:
  /// **'Did you drink water today?'**
  String get waterReminder;

  /// No description provided for @waterCups.
  ///
  /// In en, this message translates to:
  /// **'{current} / {target} cups'**
  String waterCups(int current, int target);

  /// No description provided for @therearenochronicdiseases.
  ///
  /// In en, this message translates to:
  /// **'There are no chronic diseases'**
  String get therearenochronicdiseases;

  /// No description provided for @therearenopermanentmedications.
  ///
  /// In en, this message translates to:
  /// **'There are no permanent medications'**
  String get therearenopermanentmedications;

  /// No description provided for @nosurgicalprocedures.
  ///
  /// In en, this message translates to:
  /// **'No surgical procedures'**
  String get nosurgicalprocedures;

  /// No description provided for @healthmeasurements.
  ///
  /// In en, this message translates to:
  /// **'Health measurements'**
  String get healthmeasurements;

  /// No description provided for @writehere.
  ///
  /// In en, this message translates to:
  /// **'Write here'**
  String get writehere;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'add'**
  String get add;

  /// No description provided for @nothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing'**
  String get nothing;

  /// No description provided for @permanentmedicine.
  ///
  /// In en, this message translates to:
  /// **'Permanent Medicine'**
  String get permanentmedicine;

  /// No description provided for @savechanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get savechanges;

  /// No description provided for @savethemedicalfile.
  ///
  /// In en, this message translates to:
  /// **'Save the medical fileSave the medical file'**
  String get savethemedicalfile;

  /// No description provided for @youhavecompletedyourdosesfortoday.
  ///
  /// In en, this message translates to:
  /// **'You have completed your doses for today ✅'**
  String get youhavecompletedyourdosesfortoday;

  /// No description provided for @addmedicationreminder.
  ///
  /// In en, this message translates to:
  /// **'Add medication reminder'**
  String get addmedicationreminder;

  /// No description provided for @namemedicine.
  ///
  /// In en, this message translates to:
  /// **'Name Medicine'**
  String get namemedicine;

  /// No description provided for @durationoftreatmentdays.
  ///
  /// In en, this message translates to:
  /// **'Duration of treatment (days):'**
  String get durationoftreatmentdays;

  /// No description provided for @dosageeg500mg.
  ///
  /// In en, this message translates to:
  /// **'الجرعة (e.g. 500mg)'**
  String get dosageeg500mg;

  /// No description provided for @numberoftimesperday.
  ///
  /// In en, this message translates to:
  /// **'Number of times per day:'**
  String get numberoftimesperday;

  /// No description provided for @savethereminder.
  ///
  /// In en, this message translates to:
  /// **'Save the reminder'**
  String get savethereminder;

  /// No description provided for @noreminders.
  ///
  /// In en, this message translates to:
  /// **'No reminders'**
  String get noreminders;

  /// No description provided for @taptoaddamedicationreminder.
  ///
  /// In en, this message translates to:
  /// **'Tap + to add a medication reminder'**
  String get taptoaddamedicationreminder;

  /// No description provided for @manual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get manual;

  /// No description provided for @doyouwanttodeletethisreminder.
  ///
  /// In en, this message translates to:
  /// **'Do you want to delete this reminder?'**
  String get doyouwanttodeletethisreminder;

  /// No description provided for @themedicationwastakentoday.
  ///
  /// In en, this message translates to:
  /// **'The medication was taken today ✅'**
  String get themedicationwastakentoday;

  /// No description provided for @themedicalfilewassuccessfullysaved.
  ///
  /// In en, this message translates to:
  /// **'The medical file was successfully saved ✅'**
  String get themedicalfilewassuccessfullysaved;

  /// No description provided for @medicalfilebeingsaved.
  ///
  /// In en, this message translates to:
  /// **'Medical file being saved'**
  String get medicalfilebeingsaved;

  /// No description provided for @medicalfileedit.
  ///
  /// In en, this message translates to:
  /// **'Medicalfileedit'**
  String get medicalfileedit;

  /// No description provided for @themedicationwastaken.
  ///
  /// In en, this message translates to:
  /// **'The Medication Was Taken'**
  String get themedicationwastaken;

  /// No description provided for @medicaldata.
  ///
  /// In en, this message translates to:
  /// **'Medical data'**
  String get medicaldata;

  /// No description provided for @chronicDisease.
  ///
  /// In en, this message translates to:
  /// **'ChronicDisease'**
  String get chronicDisease;

  /// No description provided for @allergies.
  ///
  /// In en, this message translates to:
  /// **'Allergies'**
  String get allergies;

  /// No description provided for @surgery.
  ///
  /// In en, this message translates to:
  /// **'Surgery'**
  String get surgery;

  /// No description provided for @patientProfile.
  ///
  /// In en, this message translates to:
  /// **'Patient Profile'**
  String get patientProfile;

  /// No description provided for @thepatienthasnotyetcompletedhismedicalfile.
  ///
  /// In en, this message translates to:
  /// **'The patient has not yet completed his medical file.'**
  String get thepatienthasnotyetcompletedhismedicalfile;

  /// No description provided for @basicdata.
  ///
  /// In en, this message translates to:
  /// **'Basic data'**
  String get basicdata;

  /// No description provided for @noallergies.
  ///
  /// In en, this message translates to:
  /// **'No allergies'**
  String get noallergies;

  /// No description provided for @permanentmedications.
  ///
  /// In en, this message translates to:
  /// **'Permanent medications'**
  String get permanentmedications;

  /// No description provided for @addCup.
  ///
  /// In en, this message translates to:
  /// **'+ Cup'**
  String get addCup;

  /// No description provided for @doyouwanttodeletethisappointment.
  ///
  /// In en, this message translates to:
  /// **'Do you want to delete this appointment?'**
  String get doyouwanttodeletethisappointment;

  /// No description provided for @cancelappointment.
  ///
  /// In en, this message translates to:
  /// **'Cancel appointment'**
  String get cancelappointment;

  /// No description provided for @myhealthmeasurements.
  ///
  /// In en, this message translates to:
  /// **'My health measurements'**
  String get myhealthmeasurements;

  /// No description provided for @qorbdoctors.
  ///
  /// In en, this message translates to:
  /// **'أطباء قُرب'**
  String get qorbdoctors;

  /// No description provided for @browsedoctorsandbookanappointment.
  ///
  /// In en, this message translates to:
  /// **'Browse doctors and book an appointment'**
  String get browsedoctorsandbookanappointment;

  /// No description provided for @familyManagement.
  ///
  /// In en, this message translates to:
  /// **'Family Management'**
  String get familyManagement;

  /// No description provided for @healthTip.
  ///
  /// In en, this message translates to:
  /// **'Health Tip'**
  String get healthTip;

  /// No description provided for @nextAppointment.
  ///
  /// In en, this message translates to:
  /// **'Next Appointment⏰'**
  String get nextAppointment;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @scheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Work Schedule'**
  String get scheduleTitle;

  /// No description provided for @workingDay.
  ///
  /// In en, this message translates to:
  /// **'Working Day'**
  String get workingDay;

  /// No description provided for @startTime.
  ///
  /// In en, this message translates to:
  /// **'Start Time'**
  String get startTime;

  /// No description provided for @endTime.
  ///
  /// In en, this message translates to:
  /// **'End Time'**
  String get endTime;

  /// No description provided for @appointmentDuration.
  ///
  /// In en, this message translates to:
  /// **'Appointment Duration'**
  String get appointmentDuration;

  /// No description provided for @byTime.
  ///
  /// In en, this message translates to:
  /// **'By appointment'**
  String get byTime;

  /// No description provided for @walkIn.
  ///
  /// In en, this message translates to:
  /// **'Walk-in'**
  String get walkIn;

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'minutes'**
  String get minutes;

  /// No description provided for @noSlots.
  ///
  /// In en, this message translates to:
  /// **'No available slots today'**
  String get noSlots;

  /// No description provided for @tryAnotherDay.
  ///
  /// In en, this message translates to:
  /// **'Try another day'**
  String get tryAnotherDay;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get arabic;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @changeLanguage.
  ///
  /// In en, this message translates to:
  /// **'Change Language'**
  String get changeLanguage;

  /// No description provided for @preExamSummary.
  ///
  /// In en, this message translates to:
  /// **'Pre-Exam Summary 📋'**
  String get preExamSummary;

  /// No description provided for @fillPreExamSummary.
  ///
  /// In en, this message translates to:
  /// **'Fill Pre-Exam Summary 📋'**
  String get fillPreExamSummary;

  /// No description provided for @editPreExamSummary.
  ///
  /// In en, this message translates to:
  /// **'Edit Pre-Exam Summary 📝'**
  String get editPreExamSummary;

  /// No description provided for @symptoms.
  ///
  /// In en, this message translates to:
  /// **'Symptoms & Complaint'**
  String get symptoms;

  /// No description provided for @symptomDuration.
  ///
  /// In en, this message translates to:
  /// **'Symptoms Onset'**
  String get symptomDuration;

  /// No description provided for @severityLevel.
  ///
  /// In en, this message translates to:
  /// **'Severity Level'**
  String get severityLevel;

  /// No description provided for @mild.
  ///
  /// In en, this message translates to:
  /// **'Mild'**
  String get mild;

  /// No description provided for @moderate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get moderate;

  /// No description provided for @severe.
  ///
  /// In en, this message translates to:
  /// **'Severe'**
  String get severe;

  /// No description provided for @chronicDiseasesAndMeds.
  ///
  /// In en, this message translates to:
  /// **'Medications or Chronic Conditions'**
  String get chronicDiseasesAndMeds;

  /// No description provided for @additionalPatientNotes.
  ///
  /// In en, this message translates to:
  /// **'Additional Patient Notes'**
  String get additionalPatientNotes;

  /// No description provided for @preExamSummarySent.
  ///
  /// In en, this message translates to:
  /// **'Pre-Exam Summary Sent ✅'**
  String get preExamSummarySent;

  /// No description provided for @savePreExamSummary.
  ///
  /// In en, this message translates to:
  /// **'Save & Send to Doctor'**
  String get savePreExamSummary;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
