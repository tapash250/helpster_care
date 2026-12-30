// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Helpster Care';

  @override
  String get navDashboard => 'Overview';

  @override
  String get navPatients => 'Patients';

  @override
  String get navAiCopilot => 'Helpster AI';

  @override
  String get navStudio => 'Studio';

  @override
  String get navChat => 'Staff Chat';

  @override
  String get navHospitals => 'Hospitals';

  @override
  String get navApprovals => 'Approvals';

  @override
  String get navPayments => 'Payments';

  @override
  String get navTreatments => 'Treatments';

  @override
  String get navDoctors => 'Doctors';

  @override
  String get navDocuments => 'Documents';

  @override
  String get navReports => 'Reports';

  @override
  String get navAnalytics => 'Analytics';

  @override
  String get navAudit => 'Audit Trail';

  @override
  String get navNotifications => 'Alerts';

  @override
  String get navSettings => 'Settings';

  @override
  String get offlineBannerTitle => 'Offline Mode — Changes Queued Locally';

  @override
  String get syncNowAction => 'Sync Now';

  @override
  String get permissionDeniedTitle => 'Access Restricted';

  @override
  String get permissionDeniedSubtitle =>
      'Your assigned role or hospital scope does not permit this action.';

  @override
  String get aiVerificationNotice =>
      'Decision support only. Licensed clinician verification is mandatory before saving or dispensing.';

  @override
  String get verifyAndSaveAction => 'Verify & Save';

  @override
  String get switchTenantHospital => 'Switch Organization / Hospital';

  @override
  String get globalSearchHint =>
      'Search patients, PAT IDs, invoices, hospitals, doctors...';

  @override
  String get staffChatIsolationBadge => 'Hospital-Isolated Channel (RLS)';

  @override
  String get newGroupChat => 'New Group';

  @override
  String get recordPaymentAction => 'Record Payment';

  @override
  String get paymentCash => 'Cash';

  @override
  String get paymentBkash => 'bKash';

  @override
  String get paymentNagad => 'Nagad';

  @override
  String get paymentCard => 'Card';

  @override
  String get changeToReturn => 'Change to Return';

  @override
  String get exportPdfQr => 'Export QR PDF';

  @override
  String get bulkZipExport => 'Bulk ZIP Export';

  @override
  String get sendEmailAction => 'Send Email';
}
