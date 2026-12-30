import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:helpster_care/app/theme/radius.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';

/// Declarative RBAC UI guard (Layer 1 of Defense-in-Depth — AGENTS.md §5).
///
/// Server-side Edge Functions and Supabase RLS always remain authoritative.
class PermissionGate extends ConsumerWidget {
  const PermissionGate({
    super.key,
    required this.permission,
    required this.child,
    this.fallback,
  });

  final String permission;
  final Widget child;
  final Widget? fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctx = ref.watch(appContextProvider);
    if (ctx.hasPermission(permission)) {
      return child;
    }
    return fallback ?? const PermissionDeniedState();
  }
}

/// Mandatory Screen State #4: Permission Denied (AGENTS.md §8).
class PermissionDeniedState extends StatelessWidget {
  const PermissionDeniedState({
    super.key,
    this.title = 'Access Restricted',
    this.subtitle = 'Your assigned role or hospital scope does not permit viewing or editing this resource.',
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shield_outlined, size: 48, color: semantic.warning),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mandatory Screen State #3: Visible Offline / Pending Sync Banner (AGENTS.md §8).
class OfflineSyncBanner extends ConsumerWidget {
  const OfflineSyncBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appCtx = ref.watch(appContextProvider);
    if (!appCtx.isOffline && appCtx.pendingSyncCount == 0) {
      return const SizedBox.shrink();
    }

    final semantic = context.helpsterColors;
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: semantic.warning.withValues(alpha: 0.14),
        border: Border(
          bottom: BorderSide(color: semantic.warning.withValues(alpha: 0.4)),
        ),
      ),
      child: Row(
        children: [
          Icon(
            appCtx.isOffline ? Icons.cloud_off_rounded : Icons.sync_rounded,
            size: 18,
            color: semantic.warning,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              appCtx.isOffline
                  ? 'Offline Mode — ${appCtx.pendingSyncCount} change(s) queued in local SQLite'
                  : '${appCtx.pendingSyncCount} offline change(s) ready to sync',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () =>
                ref.read(appContextProvider.notifier).clearPendingSync(),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
            ),
            child: const Text('Sync Now'),
          ),
        ],
      ),
    );
  }
}
