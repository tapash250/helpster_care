import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/radius.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/auth_service.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/features/authentication/controllers/auth_controller.dart';
import 'package:helpster_care/features/dashboard/providers/dashboard_provider.dart';
import 'package:helpster_care/features/document_studio/controllers/document_studio_controller.dart';
import 'package:helpster_care/features/hospitals/providers/hospital_list_provider.dart';
import 'package:helpster_care/features/patients/providers/patient_list_provider.dart';
import 'package:helpster_care/features/payments/controllers/payment_controller.dart';
import 'package:helpster_care/features/settings/providers/settings_providers.dart';
import 'package:helpster_care/features/staff_chat/controllers/staff_chat_controller.dart';
import 'package:helpster_care/shared/widgets/confirm_dialog.dart';
import 'package:helpster_care/shared/widgets/glowing_theme_toggle.dart';

/// Production Settings screen (shell-embedded — no duplicate AppBar).
///
/// Covers:
/// - Account & Role/Hospital Scope summary
/// - Appearance (Light/Dark/System + GlowingThemeToggle) & Language (EN/BN)
/// - Offline Sync Queue & Biometric App Lock
/// - Notification Preferences
/// - Privacy Policy, Terms of Service, and Health & AI Decision-Support Disclaimer
/// - Sign Out, Sign Out All Devices, and Google Play Mandatory Account Deletion
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;
    final settings = ref.watch(settingsProvider);
    final appCtx = ref.watch(appContextProvider);
    final currentUser = ref.watch(currentUserProvider);
    final isDark = theme.brightness == Brightness.dark;
    final isBn = appCtx.isBangla;

    final displayName = currentUser?.fullName ??
        (appCtx.profileFullName.isNotEmpty ? appCtx.profileFullName : 'Account');
    final displayEmail = currentUser?.email ?? appCtx.profileEmail;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xxl,
      ),
      children: <Widget>[
        // ── Page Header (no nested AppBar) ─────────────────────────
        Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    isBn ? 'সেটিংস ও নিরাপত্তা' : 'Settings & Security',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${appCtx.activeTenant.name} · ${appCtx.activeHospital.name}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: semantic.brandTeal.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'v${settings.appVersion}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: semantic.brandTeal,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // ── Account Card ───────────────────────────────────────────
        _SettingsCard(
          title: isBn ? 'অ্যাকাউন্ট' : 'Account',
          children: <Widget>[
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => context.push('/settings/profile'),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 12,
                ),
                child: Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: semantic.heroMid,
                      child: Text(
                        _initials(displayName),
                        style: const TextStyle(
                          color: Color(0xFF5EEAD4),
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            displayName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            displayEmail,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Role: ${appCtx.activeRoleCode} · ${appCtx.grantedPermissions.length} permissions',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: semantic.brandTeal,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // ── Appearance, Language & Sync ────────────────────────────
        _SettingsCard(
          title: isBn ? 'থিম, ভাষা ও সিঙ্ক' : 'Appearance, Language & Sync',
          children: <Widget>[
            ListTile(
              leading: Icon(
                isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
              ),
              title: Text(isBn ? 'ডার্ক / লাইট মোড' : 'Dark / Light Theme'),
              subtitle: Text(
                appCtx.themeMode == ThemeMode.system
                    ? 'Following system theme'
                    : (isDark ? 'Dark Obsidian Forest' : 'Light Clinical'),
              ),
              trailing: GlowingThemeToggle(
                isDark: isDark,
                onToggle: (dark) =>
                    ref.read(appContextProvider.notifier).toggleDarkMode(dark),
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.translate_rounded),
              title: Text(isBn ? 'ভাষা (Language)' : 'Language (ভাষা)'),
              subtitle: Text(isBn ? 'বাংলা (Bangladesh)' : 'English (US)'),
              trailing: FilledButton.tonal(
                onPressed: () =>
                    ref.read(appContextProvider.notifier).toggleLocale(),
                child: Text(isBn ? 'Switch to EN' : 'বাংলায় দেখুন'),
              ),
            ),
            const Divider(height: 1),
            SwitchListTile(
              secondary: Icon(
                appCtx.isOffline
                    ? Icons.cloud_off_rounded
                    : Icons.cloud_done_rounded,
              ),
              title: const Text('Offline-First Mode'),
              subtitle: Text(
                appCtx.isOffline
                    ? 'Working locally · ${appCtx.pendingSyncCount} pending changes'
                    : 'Connected · Changes sync automatically',
              ),
              value: appCtx.isOffline,
              onChanged: (offline) =>
                  ref.read(appContextProvider.notifier).setOffline(offline),
            ),
            const Divider(height: 1),
            SwitchListTile(
              secondary: const Icon(Icons.fingerprint_rounded),
              title: const Text('Biometric Re-Authentication'),
              subtitle: const Text(
                'Require fingerprint or device lock for sensitive actions',
              ),
              value: appCtx.biometricEnabled,
              onChanged: (enabled) => _toggleBiometric(context, ref, enabled),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // ── Notifications ──────────────────────────────────────────
        _SettingsCard(
          title: isBn ? 'বিজ্ঞপ্তি' : 'Notifications',
          children: <Widget>[
            _SettingsSwitch(
              icon: Icons.notifications_active_outlined,
              title: 'Push Notifications',
              subtitle: 'Receive clinical & approval alerts on this device',
              value: settings.pushEnabled,
              onChanged: (_) =>
                  ref.read(settingsProvider.notifier).togglePushEnabled(),
            ),
            _SettingsSwitch(
              icon: Icons.verified_user_outlined,
              title: 'Approval Updates',
              subtitle: 'When charity case approvals are submitted or reviewed',
              value: settings.notifyOnApproval,
              onChanged: (_) => ref
                  .read(settingsProvider.notifier)
                  .toggleApprovalNotifications(),
            ),
            _SettingsSwitch(
              icon: Icons.event_repeat_outlined,
              title: 'Follow-up Reminders',
              subtitle: 'When patient follow-up visits are due or overdue',
              value: settings.notifyOnFollowup,
              onChanged: (_) => ref
                  .read(settingsProvider.notifier)
                  .toggleFollowupNotifications(),
            ),
            _SettingsSwitch(
              icon: Icons.medical_services_outlined,
              title: 'Treatment & OT Updates',
              subtitle: 'When surgery schedules or treatment statuses change',
              value: settings.notifyOnTreatmentUpdate,
              onChanged: (_) => ref
                  .read(settingsProvider.notifier)
                  .toggleTreatmentNotifications(),
            ),
            _SettingsSwitch(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'Hospital Staff Messages',
              subtitle: 'New direct and group messages in your hospital scope',
              value: settings.notifyOnMessage,
              onChanged: (_) => ref
                  .read(settingsProvider.notifier)
                  .toggleMessageNotifications(),
            ),
            _SettingsSwitch(
              icon: Icons.email_outlined,
              title: 'Daily Email Digest',
              subtitle: 'Summary of case pipeline and bed occupancy',
              value: settings.emailDigest,
              onChanged: (_) =>
                  ref.read(settingsProvider.notifier).toggleEmailDigest(),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // ── Legal, Privacy & Health Apps Compliance ────────────────
        _SettingsCard(
          title: isBn
              ? 'গোপনীয়তা, স্বাস্থ্য নিরাপত্তা ও আইনি তথ্য'
              : 'Privacy, Clinical Safety & Legal',
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.health_and_safety_outlined),
              title: const Text('Health & AI Clinical Disclaimer'),
              subtitle: const Text(
                'Decision-support scope & mandatory clinician verification',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _showInfoSheet(
                context,
                title: 'Health & AI Clinical Disclaimer',
                body:
                    'Helpster Care is a humanitarian patient case management and '
                    'hospital coordination platform. All AI Copilot modules '
                    '(Patient Summary, Medical OCR, Diagnosis Assistance, Treatment '
                    'Support, and Prescription Drafting) are non-diagnostic clinical '
                    'decision-support tools only.\n\n'
                    '• AI never modifies clinical records or finalizes prescriptions autonomously.\n'
                    '• A licensed clinician must review and verify every clinical output.\n'
                    '• Helpster Care is not an emergency monitoring or life-support device. '
                    'For medical emergencies, contact local emergency services immediately.',
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Privacy Policy & Data Safety'),
              subtitle: const Text(
                'How we collect, encrypt, scope, and protect health data',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _showInfoSheet(
                context,
                title: 'Privacy Policy & Data Safety',
                body:
                    '1. Data Collected: Staff identity (name, work email, role, '
                    'hospital assignment) and authorized patient case records entered '
                    'by verified charity personnel.\n\n'
                    '2. Security & Isolation: All network traffic uses HTTPS/TLS. '
                    'Database access is strictly isolated per tenant and hospital via '
                    'PostgreSQL Row-Level Security (RLS). Local databases and cached '
                    'documents are excluded from Android cloud backups and device transfers.\n\n'
                    '3. No Data Sale or Ads: Helpster Care contains zero third-party '
                    'advertising SDKs and never sells or shares personal or health data '
                    'for marketing.\n\n'
                    '4. Account & Data Deletion: You may delete your account and '
                    'associated personal data directly in-app (below) or via our web '
                    'deletion portal. Compliance audit logs required by healthcare '
                    'regulations are anonymized according to institutional retention policy.\n\n'
                    'Contact: privacy@helpstercare.org',
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text('Terms of Service'),
              subtitle: const Text('Authorized clinical & charity use terms'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _showInfoSheet(
                context,
                title: 'Terms of Service',
                body:
                    'Use of Helpster Care is restricted to authorized healthcare '
                    'coordinators, clinicians, field officers, administrators, and '
                    'auditors operating under an approved partner charity or hospital.\n\n'
                    '• Users must protect patient confidentiality and never share '
                    'credentials or screenshots containing Protected Health Information (PHI).\n'
                    '• Role-based permissions and hospital scoping are enforced by backend '
                    'RLS policies; unauthorized access attempts are logged in the immutable '
                    'compliance audit trail.\n'
                    '• Licensed medical decisions remain solely the responsibility of '
                    'qualified attending clinicians.',
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('App Version'),
              trailing: Text(
                settings.appVersion,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // ── Session & Account Deletion Controls ────────────────────
        _SettingsCard(
          title: isBn ? 'সেশন ও অ্যাকাউন্ট পরিচালনা' : 'Session & Account Controls',
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: () => _handleLogout(context, ref, allDevices: false),
                    icon: Icon(Icons.logout_rounded, color: theme.colorScheme.error),
                    label: Text(
                      'Sign Out This Device',
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: theme.colorScheme.error),
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: () => _handleLogout(context, ref, allDevices: true),
                    icon: const Icon(Icons.devices_other_rounded),
                    label: const Text('Sign Out All Devices'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton.icon(
                    onPressed: () => _handleAccountDeletion(context, ref),
                    icon: Icon(
                      Icons.delete_forever_rounded,
                      color: theme.colorScheme.error,
                    ),
                    label: Text(
                      'Delete Account & Associated Data',
                      style: TextStyle(
                        color: theme.colorScheme.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : 'HC';
  }

  Future<void> _toggleBiometric(
    BuildContext context,
    WidgetRef ref,
    bool enable,
  ) async {
    if (!enable) {
      ref.read(appContextProvider.notifier).setBiometricEnabled(false);
      return;
    }
    final authService = ref.read(authServiceProvider);
    final available = await authService.isBiometricAvailable();
    if (!available) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Biometric hardware or device screen lock is not configured on this device.',
            ),
          ),
        );
      }
      return;
    }
    final ok = await authService.authenticateWithBiometrics(
      reason: 'Confirm biometrics to enable Helpster Care app lock',
    );
    if (ok) {
      ref.read(appContextProvider.notifier).setBiometricEnabled(true);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Biometric re-authentication enabled.')),
        );
      }
    }
  }

  Future<void> _clearWorkspaceCaches(WidgetRef ref) async {
    ref.read(authControllerProvider.notifier).resetState();
    ref.read(appContextProvider.notifier).resetOnSignOut();
    ref.read(settingsProvider.notifier).resetDefaults();
    ref.invalidate(hospitalRepositoryProvider);
    ref.invalidate(hospitalListControllerProvider);
    ref.invalidate(dashboardControllerProvider);
    ref.invalidate(patientListControllerProvider);
    ref.invalidate(documentStudioProvider);
    ref.invalidate(paymentsProvider);
    ref.invalidate(staffChatProvider);
  }

  Future<void> _handleLogout(
    BuildContext context,
    WidgetRef ref, {
    required bool allDevices,
  }) async {
    final confirmed = await showConfirmDialog(
      context,
      title: allDevices ? 'Sign Out All Devices' : 'Sign Out',
      message: allDevices
          ? 'This will revoke your active sessions across all phones and browsers and clear local cached credentials.'
          : 'Are you sure you want to sign out and clear cached session tokens on this device?',
      confirmLabel: allDevices ? 'Sign Out All' : 'Sign Out',
      isDestructive: true,
    );
    if (confirmed != true) return;

    final authService = ref.read(authServiceProvider);
    if (allDevices) {
      await authService.signOutAllDevices();
    } else {
      await authService.signOut();
    }
    await _clearWorkspaceCaches(ref);
    if (context.mounted) {
      context.go('/login');
    }
  }

  Future<void> _handleAccountDeletion(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Account Permanently',
      message:
          'This permanently deletes your staff account, profile details, and local session data. '
          'Institutional medical records and compliance audit logs required by healthcare regulations '
          'are retained in anonymized form per our Privacy Policy. This action cannot be undone.',
      confirmLabel: 'Delete Permanently',
      isDestructive: true,
    );
    if (confirmed != true) return;

    final result =
        await ref.read(authServiceProvider).requestAccountDeletion();
    await _clearWorkspaceCaches(ref);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          duration: const Duration(seconds: 4),
        ),
      );
      context.go('/login');
    }
  }

  void _showInfoSheet(
    BuildContext context, {
    required String title,
    required String body,
  }) {
    final theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  body,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.48),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Material(
          color: semantic.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: semantic.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _SettingsSwitch extends StatelessWidget {
  const _SettingsSwitch({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      secondary: Icon(icon),
      title: Text(title),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodySmall,
      ),
      value: value,
      onChanged: onChanged,
    );
  }
}
