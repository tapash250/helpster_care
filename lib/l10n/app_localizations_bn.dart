// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bengali Bangla (`bn`).
class AppLocalizationsBn extends AppLocalizations {
  AppLocalizationsBn([String locale = 'bn']) : super(locale);

  @override
  String get appTitle => 'হেল্পস্টার কেয়ার';

  @override
  String get navDashboard => 'সারসংক্ষেপ';

  @override
  String get navPatients => 'রোগী';

  @override
  String get navAiCopilot => 'হেল্পস্টার এআই';

  @override
  String get navStudio => 'স্টুডিও';

  @override
  String get navChat => 'স্টাফ চ্যাট';

  @override
  String get navHospitals => 'হাসপাতাল';

  @override
  String get navApprovals => 'অনুমোদন';

  @override
  String get navPayments => 'পেমেন্ট';

  @override
  String get navTreatments => 'চিকিৎসা';

  @override
  String get navDoctors => 'ডাক্তার';

  @override
  String get navDocuments => 'ডকুমেন্ট';

  @override
  String get navReports => 'রিপোর্ট';

  @override
  String get navAnalytics => 'বিশ্লেষণ';

  @override
  String get navAudit => 'অডিট লগ';

  @override
  String get navNotifications => 'নোটিফিকেশন';

  @override
  String get navSettings => 'সেটিংস';

  @override
  String get offlineBannerTitle =>
      'অফলাইন মোড — পরিবর্তনগুলো স্থানীয়ভাবে সংরক্ষিত';

  @override
  String get syncNowAction => 'সিঙ্ক করুন';

  @override
  String get permissionDeniedTitle => 'প্রবেশাধিকার সীমিত';

  @override
  String get permissionDeniedSubtitle =>
      'আপনার ভূমিকা বা হাসপাতালের পরিসর এই কাজের অনুমতি দেয় না।';

  @override
  String get aiVerificationNotice =>
      'শুধুমাত্র সিদ্ধান্ত সহায়তার জন্য। সংরক্ষণ বা প্রেসক্রাইব করার আগে নিবন্ধিত চিকিৎসকের যাচাই বাধ্যতামূলক।';

  @override
  String get verifyAndSaveAction => 'যাচাই ও সংরক্ষণ';

  @override
  String get switchTenantHospital => 'সংস্থা / হাসপাতাল পরিবর্তন করুন';

  @override
  String get globalSearchHint =>
      'রোগী, PAT আইডি, ইনভয়েস, হাসপাতাল, ডাক্তার খুঁজুন...';

  @override
  String get staffChatIsolationBadge => 'হাসপাতাল-সুরক্ষিত চ্যানেল (RLS)';

  @override
  String get newGroupChat => 'নতুন গ্রুপ';

  @override
  String get recordPaymentAction => 'পেমেন্ট নথিভুক্ত করুন';

  @override
  String get paymentCash => 'নগদ';

  @override
  String get paymentBkash => 'বিকাশ';

  @override
  String get paymentNagad => 'নগদ (Nagad)';

  @override
  String get paymentCard => 'কার্ড';

  @override
  String get changeToReturn => 'ফেরতযোগ্য টাকা';

  @override
  String get exportPdfQr => 'QR পিডিএফ এক্সপোর্ট';

  @override
  String get bulkZipExport => 'বাল্ক ZIP এক্সপোর্ট';

  @override
  String get sendEmailAction => 'ইমেইল পাঠান';
}
