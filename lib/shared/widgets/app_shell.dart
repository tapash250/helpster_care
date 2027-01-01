import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/radius.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/auth_service.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/shared/widgets/global_search_sheet.dart';
import 'package:helpster_care/shared/widgets/glowing_press_button.dart';
import 'package:helpster_care/shared/widgets/glowing_theme_toggle.dart';
import 'package:helpster_care/shared/widgets/permission_gate.dart';

/// Adaptive Material 3 navigation shell visually matched to the official
/// Helpster Care Android prototype (`MainActivity.java`):
///
/// - Always-Dark-Forest (`#062825`) Top App Bar with:
///   - `34×34` rounded squircle official app logo badge (opens full 18-module drawer)
///   - Official 3D `Helpster Care` wordmark + mint role/hospital scope subtitle
///   - Harmonized `বাং/EN` pill, `GlowingThemeToggle`, and `#5EEAD4` Role Initials avatar
/// - Symmetrical 5-slot Bottom Navigation Bar:
///   `[ Overview ] [ Patients (badge) ] (( [LOGO] AI )) [ Hospitals ] [ Chat (badge) ]`
/// - Contextual Extended Floating Action Button (`+ New Patient` / `+ Hospital` / `+ New Group`)
///   with pressed-only orbiting glowing rim effect across every interactive control.
class HelpsterAppShell extends ConsumerWidget {
  const HelpsterAppShell({
    super.key,
    required this.currentPath,
    required this.child,
  });

  final String currentPath;
  final Widget child;

  static const List<_NavItem> _primaryBottomItems = <_NavItem>[
    _NavItem(
      path: '/',
      labelEn: 'Overview',
      labelBn: 'ওভারভিউ',
      icon: Icons.grid_view_rounded,
    ),
    _NavItem(
      path: '/patients',
      labelEn: 'Patients',
      labelBn: 'রোগী',
      icon: Icons.people_outline_rounded,
    ),
    _NavItem(
      path: '/ai-copilot',
      labelEn: 'AI',
      labelBn: 'এআই',
      icon: Icons.auto_awesome_rounded,
    ),
    _NavItem(
      path: '/hospitals',
      labelEn: 'Hospitals',
      labelBn: 'হাসপাতাল',
      icon: Icons.local_hospital_outlined,
    ),
    _NavItem(
      path: '/staff-chat',
      labelEn: 'Chat',
      labelBn: 'চ্যাট',
      icon: Icons.chat_bubble_outline_rounded,
    ),
  ];

  static const List<_NavItem> _drawerModules = <_NavItem>[
    _NavItem(
      path: '/',
      labelEn: 'Dashboard Overview',
      labelBn: 'ড্যাশবোর্ড ওভারভিউ',
      icon: Icons.dashboard_rounded,
    ),
    _NavItem(
      path: '/patients',
      labelEn: 'Patients & Intake',
      labelBn: 'রোগী ও নিবন্ধন',
      icon: Icons.people_alt_rounded,
    ),
    _NavItem(
      path: '/patient-timeline',
      labelEn: 'Patient Timeline',
      labelBn: 'রোগীর টাইমলাইন',
      icon: Icons.timeline_rounded,
    ),
    _NavItem(
      path: '/treatments',
      labelEn: 'Treatments & OT',
      labelBn: 'চিকিৎসা ও ওটি',
      icon: Icons.medical_services_rounded,
    ),
    _NavItem(
      path: '/hospitals',
      labelEn: 'Hospitals & Bed Map',
      labelBn: 'হাসপাতাল ও বেড ম্যাপ',
      icon: Icons.local_hospital_rounded,
    ),
    _NavItem(
      path: '/doctors',
      labelEn: 'Doctors Directory',
      labelBn: 'চিকিৎসক তালিকা',
      icon: Icons.badge_rounded,
    ),
    _NavItem(
      path: '/approvals',
      labelEn: 'Approvals Desk',
      labelBn: 'অনুমোদন ডেস্ক',
      icon: Icons.verified_user_rounded,
    ),
    _NavItem(
      path: '/documents',
      labelEn: 'Medical Vault',
      labelBn: 'মেডিকেল ডকুমেন্ট',
      icon: Icons.folder_special_rounded,
    ),
    _NavItem(
      path: '/document-studio',
      labelEn: 'Document Studio & QR',
      labelBn: 'ডকুমেন্ট স্টুডিও ও কিউআর',
      icon: Icons.description_rounded,
    ),
    _NavItem(
      path: '/payments',
      labelEn: 'Bangladesh Payments',
      labelBn: 'পেমেন্টস (bKash/Nagad)',
      icon: Icons.payments_rounded,
    ),
    _NavItem(
      path: '/staff-chat',
      labelEn: 'Hospital Staff Chat',
      labelBn: 'হাসপাতাল স্টাফ চ্যাট',
      icon: Icons.chat_bubble_rounded,
    ),
    _NavItem(
      path: '/ai-copilot',
      labelEn: 'Helpster AI Copilot',
      labelBn: 'হেল্পস্টার এআই',
      icon: Icons.auto_awesome_rounded,
    ),
    _NavItem(
      path: '/notifications',
      labelEn: 'Notifications',
      labelBn: 'বিজ্ঞপ্তি',
      icon: Icons.notifications_rounded,
    ),
    _NavItem(
      path: '/reports',
      labelEn: 'Reports & Export',
      labelBn: 'রিপোর্ট ও এক্সপোর্ট',
      icon: Icons.assessment_rounded,
    ),
    _NavItem(
      path: '/analytics',
      labelEn: 'Analytics & Quotas',
      labelBn: 'বিশ্লেষণ ও কোটা',
      icon: Icons.insights_rounded,
    ),
    _NavItem(
      path: '/audit',
      labelEn: 'Compliance Audit Log',
      labelBn: 'অডিট লগ',
      icon: Icons.policy_rounded,
    ),
    _NavItem(
      path: '/settings',
      labelEn: 'Settings & Sync',
      labelBn: 'সেটিংস ও সিঙ্ক',
      icon: Icons.settings_rounded,
    ),
    _NavItem(
      path: '/settings/help',
      labelEn: 'Help & Support',
      labelBn: 'সহায়তা ও সাপোর্ট',
      icon: Icons.help_outline_rounded,
    ),
  ];

  int _selectedBottomIndex() {
    if (currentPath.startsWith('/patients') ||
        currentPath.startsWith('/approvals')) {
      return 1;
    }
    if (currentPath.startsWith('/ai-copilot')) return 2;
    if (currentPath.startsWith('/hospitals') ||
        currentPath.startsWith('/document-studio') ||
        currentPath.startsWith('/payments')) {
      return 3;
    }
    if (currentPath.startsWith('/staff-chat')) return 4;
    return 0;
  }

  String _roleInitials(String roleCode) {
    switch (roleCode.toUpperCase()) {
      case 'SUPER_ADMIN':
        return 'SA';
      case 'ADMIN':
        return 'AD';
      case 'CASE_MANAGER':
        return 'CM';
      case 'DOCTOR':
        return 'DR';
      case 'FIELD_OFFICER':
        return 'FO';
      case 'VOLUNTEER':
        return 'VL';
      case 'AUDITOR':
        return 'AU';
      default:
        return 'HC';
    }
  }

  String _roleLabel(String roleCode, bool isBn) {
    switch (roleCode.toUpperCase()) {
      case 'SUPER_ADMIN':
        return isBn ? 'সুপার অ্যাডমিন' : 'Super Admin';
      case 'ADMIN':
        return isBn ? 'অ্যাডমিন' : 'Admin';
      case 'CASE_MANAGER':
        return isBn ? 'কেস ম্যানেজার' : 'Case Manager';
      case 'DOCTOR':
        return isBn ? 'চিকিৎসক' : 'Doctor';
      case 'FIELD_OFFICER':
        return isBn ? 'ফিল্ড অফিসার' : 'Field Officer';
      case 'VOLUNTEER':
        return isBn ? 'স্বেচ্ছাসেবক' : 'Volunteer';
      case 'AUDITOR':
        return isBn ? 'অডিটর' : 'Auditor';
      default:
        return roleCode;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appCtx = ref.watch(appContextProvider);
    final semantic = context.helpsterColors;
    final isWide = MediaQuery.sizeOf(context).width >= 840;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBn = appCtx.isBangla;
    final selectedIdx = _selectedBottomIndex();
    final isActionableRoute = currentPath == '/' ||
        currentPath.startsWith('/patients') ||
        currentPath.startsWith('/hospitals') ||
        currentPath.startsWith('/treatments');
    final canPerformFabAction = currentPath.startsWith('/hospitals')
        ? appCtx.hasPermission('hospital.create')
        : appCtx.hasPermission('patient.create');
    final showFab = isActionableRoute && canPerformFabAction;

    final scopeShort = appCtx.isSuperAdmin
        ? (isBn ? 'সকল হাসপাতাল' : 'All Hospitals')
        : appCtx.activeHospital.name;
    final roleSubtitle =
        '${_roleLabel(appCtx.activeRoleCode, isBn)} · $scopeShort';

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
            showGlobalSearchSheet(context),
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
            showGlobalSearchSheet(context),
      },
      child: Focus(
        autofocus: false,
        child: PopScope(
          canPop: currentPath == '/',
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && currentPath != '/') {
              HapticFeedback.selectionClick();
              context.go('/');
            }
          },
          child: Scaffold(
            backgroundColor: semantic.canvas,
            drawer: isWide ? null : _ModuleDrawer(currentPath: currentPath),
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(60),
              child: Container(
                color: semantic.heroStart,
                child: SafeArea(
                  bottom: false,
                  child: Container(
                    height: 60,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(
                      children: [
                        // 34x34 Official App Logo Squircle Badge (opens 18-module drawer)
                        Builder(
                          builder: (innerCtx) {
                            return Tooltip(
                              message: isWide
                                  ? 'Dashboard Overview'
                                  : 'Open Navigation Menu',
                              child: Semantics(
                                button: true,
                                label: isWide
                                    ? 'Dashboard Overview'
                                    : 'Open navigation drawer',
                                child: GlowingPressButton(
                                  borderRadius: 10,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    if (!isWide) {
                                      Scaffold.of(innerCtx).openDrawer();
                                    } else {
                                      context.go('/');
                                    }
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 7,
                                    ),
                                    child: Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(9),
                                        border: Border.all(
                                          color: const Color(0x66FFCC66),
                                          width: 1.2,
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: Image.asset(
                                        'assets/images/brand_logo_icon.png',
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => const Icon(
                                          Icons.health_and_safety_rounded,
                                          color: Color(0xFF5EEAD4),
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 8),

                        // 3D Sculpted "Helpster Care" Wordmark + Mint Scope Subtitle
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                height: 20,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Image.asset(
                                    'assets/images/brand_wordmark.png',
                                    height: 20,
                                    fit: BoxFit.contain,
                                    semanticLabel: 'Helpster Care',
                                    errorBuilder: (_, _, _) => const Text(
                                      'Helpster Care',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                roleSubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF8CD0C9),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),

                        // Global Smart Search button (Ctrl+K / Cmd+K)
                        Tooltip(
                          message: isBn
                              ? 'গ্লোবাল সার্চ'
                              : 'Global Search (Ctrl+K)',
                          child: Semantics(
                            button: true,
                            label: 'Global Search',
                            child: GlowingPressButton(
                              borderRadius: 99,
                              onTap: () => showGlobalSearchSheet(context),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: const Color(0x1DFFFFFF),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0x445EEAD4),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.search_rounded,
                                    color: Colors.white,
                                    size: 17,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),

                        // Harmonized EN / বাংলা Pill Button
                        Tooltip(
                          message: isBn
                              ? 'Switch language to English'
                              : 'ভাষা বাংলায় পরিবর্তন করুন',
                          child: Semantics(
                            button: true,
                            label: isBn
                                ? 'Switch language to English'
                                : 'Switch language to Bangla',
                            child: GlowingPressButton(
                              borderRadius: 99,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                ref
                                    .read(appContextProvider.notifier)
                                    .toggleLocale();
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Container(
                                  height: 32,
                                  constraints: const BoxConstraints(
                                    minWidth: 36,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: const Color(0x1DFFFFFF),
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(
                                      color: const Color(0x445EEAD4),
                                    ),
                                  ),
                                  child: Text(
                                    isBn ? 'EN' : 'বাং',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),

                        // Harmonized 54x32 Glowing Light/Dark Capsule Toggle
                        GlowingThemeToggle(
                          isDark: isDark,
                          width: 54,
                          height: 32,
                          onToggle: (dark) => ref
                              .read(appContextProvider.notifier)
                              .toggleDarkMode(dark),
                        ),
                        const SizedBox(width: 5),

                        // Harmonized 34x34 Mint Role Initials Avatar (opens Role & Hospital Sheet)
                        Tooltip(
                          message: isBn
                              ? 'অ্যাকাউন্ট ও হাসপাতাল স্কোপ'
                              : 'Account & Hospital Scope',
                          child: Semantics(
                            button: true,
                            label: 'Open account and hospital scope switcher',
                            child: GlowingPressButton(
                              borderRadius: 99,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                _showContextSwitcher(context, ref);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 7,
                                ),
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF5EEAD4),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFFA7F3D0),
                                    ),
                                  ),
                                  child: Text(
                                    _roleInitials(appCtx.activeRoleCode),
                                    style: const TextStyle(
                                      color: Color(0xFF05221F),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            body: Row(
              children: [
                if (isWide)
                  NavigationRail(
                    extended: MediaQuery.sizeOf(context).width >= 1180,
                    selectedIndex: selectedIdx,
                    onDestinationSelected: (idx) {
                      HapticFeedback.selectionClick();
                      context.go(_primaryBottomItems[idx].path);
                    },
                    destinations: _primaryBottomItems
                        .map(
                          (item) => NavigationRailDestination(
                            icon: Icon(item.icon),
                            label: Text(isBn ? item.labelBn : item.labelEn),
                          ),
                        )
                        .toList(),
                    trailing: Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: IconButton(
                            tooltip: 'All Modules & Settings',
                            icon: const Icon(Icons.settings_rounded),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              context.go('/settings');
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: Column(
                    children: [
                      if (appCtx.isOffline)
                        Container(
                          width: double.infinity,
                          color: const Color(0xFFB45309),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.wifi_off_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isBn
                                      ? 'অফলাইন মোড · ${appCtx.pendingSyncCount}টি পরিবর্তন সারিবদ্ধ'
                                      : 'Offline Mode · ${appCtx.pendingSyncCount} mutation(s) queued',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              GlowingPressButton(
                                borderRadius: 99,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  ref
                                      .read(appContextProvider.notifier)
                                      .setOffline(!appCtx.isOffline);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFDE68A),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    isBn ? 'সিঙ্ক করুন' : 'Reconnect & Sync',
                                    style: const TextStyle(
                                      color: Color(0xFF451A03),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      Expanded(child: child),
                    ],
                  ),
                ),
              ],
            ),
            floatingActionButton: showFab
                ? _ContextualPrototypeFab(
                    currentPath: currentPath,
                    isBn: isBn,
                  )
                : null,
            bottomNavigationBar: isWide
                ? null
                : _SymmetricalBottomBar(
                    items: _primaryBottomItems,
                    selectedIndex: selectedIdx,
                    isBn: isBn,
                    onSelect: (path) {
                      HapticFeedback.selectionClick();
                      context.go(path);
                    },
                  ),
          ),
        ),
      ),
    );
  }

  void _showContextSwitcher(BuildContext context, WidgetRef ref) {
    final appCtx = ref.read(appContextProvider);
    final semantic = context.helpsterColors;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: semantic.card,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Organization, Hospital & Role Scope',
                  style: Theme.of(sheetCtx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Access is strictly scoped to your authenticated role and assigned hospital via Supabase RLS.',
                  style: Theme.of(sheetCtx).textTheme.bodySmall?.copyWith(
                        color: semantic.muted,
                      ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Active Role',
                  style: Theme.of(sheetCtx).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Chip(
                  avatar: const Icon(Icons.verified_user_outlined, size: 16),
                  label: Text(
                    appCtx.activeRoleCode.isNotEmpty
                        ? appCtx.activeRoleCode.replaceAll('_', ' ')
                        : 'Authenticated Staff',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Active Organization',
                  style: Theme.of(sheetCtx).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: AppSpacing.xs),
                if (appCtx.tenants.isEmpty)
                  Text(
                    appCtx.activeTenant.name,
                    style: Theme.of(sheetCtx).textTheme.bodySmall?.copyWith(
                          color: semantic.muted,
                        ),
                  )
                else
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: appCtx.tenants.map((t) {
                      final selected = t.id == appCtx.activeTenantId;
                      return ChoiceChip(
                        label: Text(t.name),
                        selected: selected,
                        onSelected: (_) {
                          ref
                              .read(appContextProvider.notifier)
                              .switchTenant(t.id);
                          Navigator.pop(sheetCtx);
                        },
                      );
                    }).toList(),
                  ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  appCtx.isSuperAdmin
                      ? 'Hospital Context (Super Admin — All Hospitals)'
                      : 'Assigned Hospital (RLS Isolated)',
                  style: Theme.of(sheetCtx).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: AppSpacing.xs),
                if (appCtx.scopedHospitals.isEmpty)
                  Text(
                    'No partner hospitals registered yet.',
                    style: Theme.of(sheetCtx).textTheme.bodySmall?.copyWith(
                          color: semantic.muted,
                        ),
                  )
                else
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: appCtx.scopedHospitals.map((h) {
                      final selected = h.id == appCtx.activeHospitalId;
                      return ChoiceChip(
                        label: Text('${h.code} · ${h.name}'),
                        selected: selected,
                        onSelected: (_) {
                          ref
                              .read(appContextProvider.notifier)
                              .switchHospital(h.id);
                          Navigator.pop(sheetCtx);
                        },
                      );
                    }).toList(),
                  ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: GlowingPressButton(
                        borderRadius: 12,
                        onTap: () {
                          Navigator.pop(sheetCtx);
                          context.go('/settings');
                        },
                        child: Container(
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: semantic.subcard,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: semantic.borderStrong),
                          ),
                          child: Text(
                            'Settings & Sync',
                            style: TextStyle(
                              color: semantic.ink,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GlowingPressButton(
                        borderRadius: 12,
                        onTap: () async {
                          Navigator.pop(sheetCtx);
                          await ref.read(authServiceProvider).signOut();
                          ref.read(appContextProvider.notifier).resetOnSignOut();
                          if (context.mounted) {
                            context.go('/login');
                          }
                        },
                        child: Container(
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: semantic.heroMid,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF2DD4BF)),
                          ),
                          child: const Text(
                            'Sign Out',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ContextualPrototypeFab extends StatelessWidget {
  const _ContextualPrototypeFab({
    required this.currentPath,
    required this.isBn,
  });

  final String currentPath;
  final bool isBn;

  @override
  Widget build(BuildContext context) {
    final semantic = context.helpsterColors;
    final isHospital = currentPath.startsWith('/hospitals');
    final isTreatments = currentPath.startsWith('/treatments');

    final String label;
    final VoidCallback onTap;
    if (isHospital) {
      label = isBn ? 'নতুন হাসপাতাল' : 'Hospital';
      onTap = () => context.push('/hospitals/new');
    } else if (isTreatments) {
      label = isBn ? 'নতুন চিকিৎসা' : 'Treatment';
      onTap = () => context.push('/treatments/create');
    } else {
      label = isBn ? 'নতুন রোগী' : 'New Patient';
      onTap = () => context.push('/patients/create');
    }

    return GlowingPressButton(
      borderRadius: 16,
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: semantic.heroMid,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF2DD4BF)),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x44062825),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.add_rounded, color: Colors.white, size: 19),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModuleDrawer extends ConsumerWidget {
  const _ModuleDrawer({required this.currentPath});

  final String currentPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appCtx = ref.watch(appContextProvider);
    final semantic = context.helpsterColors;
    final isBn = appCtx.isBangla;

    return Drawer(
      backgroundColor: semantic.card,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[semantic.heroStart, semantic.heroMid],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: const Color(0x66FFCC66),
                        width: 1.2,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      'assets/images/brand_logo_icon.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Image.asset(
                          'assets/images/brand_wordmark.png',
                          height: 20,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${appCtx.activeRoleCode} · ${appCtx.activeHospital.code}',
                          style: const TextStyle(
                            color: Color(0xFF8CD0C9),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                children: HelpsterAppShell._drawerModules.map((item) {
                  final selected = item.path == '/'
                      ? currentPath == '/'
                      : currentPath.startsWith(item.path);
                  final tile = ListTile(
                    dense: true,
                    leading: Icon(
                      item.icon,
                      color: selected ? semantic.aiAccent : semantic.muted,
                    ),
                    title: Text(
                      isBn ? item.labelBn : item.labelEn,
                      style: TextStyle(
                        color: selected ? semantic.ink : semantic.muted,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    selected: selected,
                    selectedTileColor: semantic.brandTealSoft,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      context.go(item.path);
                    },
                  );
                  if (item.path == '/audit') {
                    return PermissionGate(
                      permission: 'audit.view',
                      child: tile,
                    );
                  }
                  return tile;
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Symmetrical 5-slot Bottom Navigation Bar with raised centered official
/// Helpster Care Logo AI medallion matching `MainActivity.renderBottomNav`.
class _SymmetricalBottomBar extends StatelessWidget {
  const _SymmetricalBottomBar({
    required this.items,
    required this.selectedIndex,
    required this.isBn,
    required this.onSelect,
  });

  final List<_NavItem> items;
  final int selectedIndex;
  final bool isBn;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final semantic = context.helpsterColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: semantic.card,
        border: Border(top: BorderSide(color: semantic.borderSubtle)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.15,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
            children: List<Widget>.generate(items.length, (i) {
              final item = items[i];
              final active = i == selectedIndex;
              final label = isBn ? item.labelBn : item.labelEn;

              // Exact center slot: Raised circular-squircle official App Logo AI medallion
              if (i == 2) {
                final ringColor = active
                    ? const Color(0xFF5EEAD4)
                    : const Color(0x88FFCC66);
                return Expanded(
                  child: GlowingPressButton(
                    borderRadius: 26,
                    onTap: () => onSelect(item.path),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Transform.translate(
                          offset: const Offset(0, -10),
                          child: Container(
                            width: 46,
                            height: 46,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: active ? semantic.heroMid : semantic.card,
                              border: Border.all(color: ringColor, width: 2),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: ringColor.withValues(
                                    alpha: active ? 0.55 : 0.30,
                                  ),
                                  blurRadius: active ? 12 : 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/images/brand_logo_icon.png',
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.auto_awesome_rounded,
                                  color: semantic.brandTealBright,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Transform.translate(
                          offset: const Offset(0, -6),
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: active
                                  ? (isDark
                                      ? semantic.brandTealBright
                                      : semantic.brandTeal)
                                  : semantic.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final tint = active
                  ? (isDark ? semantic.brandTealBright : semantic.brandTeal)
                  : semantic.subtle;

              return Expanded(
                child: GlowingPressButton(
                  borderRadius: 14,
                  onTap: () => onSelect(item.path),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 50,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: active
                                  ? BoxDecoration(
                                      color: semantic.brandTealSoft,
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(
                                        color: semantic.brandTealBorder,
                                      ),
                                    )
                                  : null,
                              child: Icon(item.icon, size: 20, color: tint),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w500,
                            color: tint,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.path,
    required this.labelEn,
    required this.labelBn,
    required this.icon,
  });

  final String path;
  final String labelEn;
  final String labelBn;
  final IconData icon;
}
