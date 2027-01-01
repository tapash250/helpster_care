import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/radius.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';

/// Displays a clear, transparent rationale dialog before requesting a
/// sensitive Android permission (camera, microphone, or photo picker), per
/// 2026 Modern Android App Standards §07 & §09.
Future<bool> showPermissionRationaleDialog(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String reason,
  required String privacyNote,
  String confirmLabel = 'Continue',
  String cancelLabel = 'Not Now',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final semantic = ctx.helpsterColors;
      return AlertDialog(
        icon: CircleAvatar(
          radius: 26,
          backgroundColor: semantic.brandTealSoft,
          child: Icon(icon, color: semantic.brandTeal, size: 26),
        ),
        title: Text(title, textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              reason,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: semantic.subcard,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: semantic.borderSubtle),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.verified_user_outlined,
                    size: 16,
                    color: semantic.brandTeal,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      privacyNote,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return result == true;
}

/// Reusable permission-denied recovery banner explaining why access is needed
/// and how to re-enable it in Android Settings (2026 Playbook §07).
class PermissionDeniedCard extends StatelessWidget {
  const PermissionDeniedCard({
    super.key,
    required this.permissionName,
    required this.explanation,
    this.onRetry,
  });

  final String permissionName;
  final String explanation;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: semantic.card,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: semantic.warning.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.lock_outline_rounded, color: semantic.warning),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  '$permissionName Access Needed',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            explanation,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Tip: Open Android Settings > Apps > Helpster Care > Permissions to enable $permissionName.',
            style: theme.textTheme.labelSmall?.copyWith(
              color: semantic.brandTeal,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (onRetry != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            FilledButton.tonalIcon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try Again'),
            ),
          ],
        ],
      ),
    );
  }
}
