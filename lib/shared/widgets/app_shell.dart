import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:helpster_care/app/theme/radius.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/shared/widgets/glowing_theme_toggle.dart';
import 'package:helpster_care/shared/widgets/permission_gate.dart';

/// Adaptive Material 3 navigation shell for Helpster Care v2.0.0 (AGENTS.md §8).
///
/// - Mobile (< 840dp): Top App Bar (3D Wordmark, EN/BN toggle, GlowingThemeToggle,
///   Tenant/Hospital switcher) + Drawer for all 18 modules + symmetrical 5-slot
///   Bottom Navigation Bar with raised centered Helpster Care Logo AI button.
/// - Tablet / Web (>= 840dp): Collapsible NavigationRail + Global Search bar.
class HelpsterAppShell extends ConsumerWidget {
  const HelpsterAppShell({
    super.key,
    required this.currentPath,
    required this.child,
  });

  final String currentPath;
  final Widget child;

  static const List<_NavItem> _primaryBottomItems = <_NavItem>[
    _NavItem(path: '/', label: 'Overview', icon: Icons.dashboard_rounded),
    _NavItem(
      path: '/patients',
      label: 'Patients',
      icon: Icons.people_alt_rounded,
    ),
    _NavItem(
      path: '/ai-copilot',
      label: 'Helpster AI',
      icon: Icons.auto_awesome_rounded,
    ),
    _NavItem(
      path: '/document-studio',
      label: 'Studio',
      icon: Icons.description_rounded,
    ),
    _NavItem(
      path: '/staff-chat',
      label: 'Chat',
      icon: Icons.chat_bubble_rounded,
    ),
  ];

  static const List<_NavItem> _drawerModules = <_NavItem>[
    _NavItem(
      path: '/',
      label: 'Dashboard Overview',
      icon: Icons.dashboard_rounded,
    ),
    _NavItem(
      path: '/patients',
      label: 'Patients & Intake',
      icon: Icons.people_alt_rounded,
    ),
    _NavItem(
      path: '/patient-timeline',
      label: 'Patient Timeline',
      icon: Icons.timeline_rounded,
    ),
    _NavItem(
      path: '/treatments',
      label: 'Treatments & OT',
      icon: Icons.medical_services_rounded,
    ),
    _NavItem(
      path: '/hospitals',
      label: 'Hospitals & Bed Map',
      icon: Icons.local_hospital_rounded,
    ),
    _NavItem(
      path: '/doctors',
      label: 'Doctors Directory',
      icon: Icons.badge_rounded,
    ),
    _NavItem(
      path: '/approvals',
      label: 'Approvals Desk',
      icon: Icons.verified_user_rounded,
    ),
    _NavItem(
      path: '/documents',
      label: 'Medical Vault',
      icon: Icons.folder_special_rounded,
    ),
    _NavItem(
      path: '/document-studio',
      label: 'Document Studio & QR',
      icon: Icons.description_rounded,
    ),
    _NavItem(
      path: '/payments',
      label: 'Bangladesh Payments',
      icon: Icons.payments_rounded,
    ),
    _NavItem(
      path: '/staff-chat',
      label: 'Hospital Staff Chat',
      icon: Icons.chat_bubble_rounded,
    ),
    _NavItem(
      path: '/ai-copilot',
      label: 'Helpster AI Copilot',
      icon: Icons.auto_awesome_rounded,
    ),
    _NavItem(
      path: '/notifications',
      label: 'Notifications',
      icon: Icons.notifications_rounded,
    ),
    _NavItem(
      path: '/reports',
      label: 'Reports & Export',
      icon: Icons.assessment_rounded,
    ),
    _NavItem(
      path: '/analytics',
      label: 'Analytics & Quotas',
      icon: Icons.insights_rounded,
    ),
    _NavItem(
      path: '/audit',
      label: 'Compliance Audit Log',
      icon: Icons.policy_rounded,
    ),
    _NavItem(
      path: '/settings',
      label: 'Settings & Sync',
      icon: Icons.settings_rounded,
    ),
  ];

  int _selectedBottomIndex() {
    if (currentPath.startsWith('/patients')) return 1;
    if (currentPath.startsWith('/ai-copilot')) return 2;
    if (currentPath.startsWith('/document-studio')) return 3;
    if (currentPath.startsWith('/staff-chat')) return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appCtx = ref.watch(appContextProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 840;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedIdx = _selectedBottomIndex();

    return Scaffold(
      appBar: AppBar(
        leadingWidth: isWide ? null : 44,
        titleSpacing: isWide ? AppSpacing.sm : 0,
        title: Row(
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Image.asset(
                  'assets/images/brand_wordmark.png',
                  height: isWide ? 26 : 22,
                  fit: BoxFit.contain,
                  semanticLabel: 'Helpster Care',
                  errorBuilder: (_, _, _) => const Text('Helpster Care'),
                ),
              ),
            ),
            if (isWide) ...[
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText:
                          'Search patients, PAT IDs, invoices, hospitals, doctors...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                    ),
                    onSubmitted: (q) {
                      if (q.trim().isNotEmpty) {
                        context.go('/patients');
                      }
                    },
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          // Compact Hospital / Tenant switcher pill
          _CompactAppBarPill(
            icon: Icons.local_hospital_outlined,
            label: appCtx.activeHospital.code,
            tooltip: 'Switch Hospital / Organization',
            onTap: () => _showContextSwitcher(context, ref),
          ),
          const SizedBox(width: 6),
          // Compact Bilingual EN / বাংলা pill
          _CompactAppBarPill(
            label: appCtx.isBangla ? 'EN' : 'বাং',
            tooltip: 'Switch Language (EN / বাংলা)',
            onTap: () => ref.read(appContextProvider.notifier).toggleLocale(),
          ),
          const SizedBox(width: 6),
          // Harmonized Light/Dark Glowing Toggle (compact on mobile)
          GlowingThemeToggle(
            isDark: isDark,
            width: isWide ? 56 : 46,
            height: isWide ? 30 : 26,
            onToggle: (dark) =>
                ref.read(appContextProvider.notifier).toggleDarkMode(dark),
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: isWide ? null : _ModuleDrawer(currentPath: currentPath),
      body: Row(
        children: [
          if (isWide)
            NavigationRail(
              extended: MediaQuery.sizeOf(context).width >= 1180,
              selectedIndex: selectedIdx,
              onDestinationSelected: (idx) =>
                  context.go(_primaryBottomItems[idx].path),
              destinations: _primaryBottomItems
                  .map(
                    (item) => NavigationRailDestination(
                      icon: Icon(item.icon),
                      label: Text(item.label),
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
                      onPressed: () => context.go('/settings'),
                    ),
                  ),
                ),
              ),
            ),
          Expanded(
            child: Column(
              children: [
                const OfflineSyncBanner(),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: isWide
          ? null
          : _SymmetricalAiBottomBar(
              selectedIndex: selectedIdx,
              onTap: (idx) => context.go(_primaryBottomItems[idx].path),
            ),
    );
  }

  void _showContextSwitcher(BuildContext context, WidgetRef ref) {
    final appCtx = ref.read(appContextProvider);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Organization & Hospital Context',
                  style: Theme.of(sheetCtx).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: appCtx.tenants.map((t) {
                    final selected = t.id == appCtx.activeTenantId;
                    return ChoiceChip(
                      label: Text(t.name),
                      selected: selected,
                      onSelected: (_) {
                        ref
                            .read(appContextProvider.notifier)
                            .switchTenant(t.id);
                        Navigator.of(sheetCtx).pop();
                      },
                    );
                  }).toList(),
                ),
                const Divider(height: AppSpacing.lg),
                ...appCtx.scopedHospitals.map((h) {
                  final selected = h.id == appCtx.activeHospitalId;
                  return ListTile(
                    leading: Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.local_hospital_outlined,
                      color: selected
                          ? Theme.of(sheetCtx).colorScheme.primary
                          : null,
                    ),
                    title: Text(h.name),
                    subtitle: Text(
                      '${h.division} • ${h.availableBeds}/${h.totalBeds} beds open • ${h.openIcuBeds} ICU',
                    ),
                    onTap: () {
                      ref
                          .read(appContextProvider.notifier)
                          .switchHospital(h.id);
                      Navigator.of(sheetCtx).pop();
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ModuleDrawer extends StatelessWidget {
  const _ModuleDrawer({required this.currentPath});

  final String currentPath;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  ClipOval(
                    child: Image.asset(
                      'assets/images/brand_logo_icon.png',
                      width: 40,
                      height: 40,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.health_and_safety_rounded, size: 36),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Helpster Care',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'v2.0.0 Unified Suite',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: HelpsterAppShell._drawerModules.length,
                itemBuilder: (context, index) {
                  final item = HelpsterAppShell._drawerModules[index];
                  final selected = item.path == '/'
                      ? currentPath == '/'
                      : currentPath.startsWith(item.path);
                  return ListTile(
                    selected: selected,
                    leading: Icon(item.icon),
                    title: Text(item.label),
                    onTap: () {
                      Navigator.of(context).pop();
                      context.go(item.path);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SymmetricalAiBottomBar extends StatelessWidget {
  const _SymmetricalAiBottomBar({
    required this.selectedIndex,
    required this.onTap,
  });

  final int selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: semantic.borderSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: List<Widget>.generate(
              HelpsterAppShell._primaryBottomItems.length,
              (index) {
                final item = HelpsterAppShell._primaryBottomItems[index];
                final active = index == selectedIndex;

                // Center slot (#2): Raised official Helpster Care logo AI medallion
                if (index == 2) {
                  return Expanded(
                    child: InkWell(
                      onTap: () => onTap(index),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: active
                                    ? semantic.aiGlow
                                    : semantic.aiAccent,
                                width: 2,
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color:
                                      (active
                                              ? semantic.aiGlow
                                              : semantic.aiAccent)
                                          .withValues(alpha: 0.30),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/images/brand_logo_icon.png',
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.auto_awesome_rounded,
                                  color: semantic.aiAccent,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: active
                                  ? semantic.aiGlow
                                  : theme.colorScheme.primary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return Expanded(
                  child: InkWell(
                    onTap: () => onTap(index),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          item.icon,
                          size: 22,
                          color: active
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: active
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: active
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({required this.path, required this.label, required this.icon});

  final String path;
  final String label;
  final IconData icon;
}

class _CompactAppBarPill extends StatelessWidget {
  const _CompactAppBarPill({
    required this.label,
    required this.onTap,
    this.icon,
    this.tooltip,
  });

  final IconData? icon;
  final String label;
  final String? tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pill = Material(
      color: theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.7),
      shape: StadiumBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.75),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 13, color: theme.colorScheme.primary),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return tooltip == null ? pill : Tooltip(message: tooltip!, child: pill);
  }
}
