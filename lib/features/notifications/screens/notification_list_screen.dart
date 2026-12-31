import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/router/app_router.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/features/approvals/routes/approval_routes.dart';
import 'package:helpster_care/features/clinical/routes/treatment_routes.dart';
import 'package:helpster_care/features/hospitals/routes/hospital_routes.dart';
import 'package:helpster_care/features/notifications/providers/notification_providers.dart';
import 'package:helpster_care/features/notifications/widgets/notification_tile.dart';
import 'package:helpster_care/features/patients/routes/patient_routes.dart';
import 'package:helpster_care/shared/widgets/widgets.dart';

/// Notifications screen (shell-embedded — no duplicate AppBar) with real
/// deep-link routing on notification tap.
class NotificationListScreen extends ConsumerStatefulWidget {
  const NotificationListScreen({super.key});

  @override
  ConsumerState<NotificationListScreen> createState() =>
      _NotificationListScreenState();
}

class _NotificationListScreenState
    extends ConsumerState<NotificationListScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notificationsAsync = ref.watch(notificationListProvider);
    final unreadAsync = ref.watch(unreadCountProvider);

    return Column(
      children: <Widget>[
        // Compact header bar
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.xs,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Notifications & Alerts',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      unreadAsync.maybeWhen(
                        data: (count) => count == 0
                            ? 'All caught up'
                            : '$count unread alert${count == 1 ? '' : 's'}',
                        orElse: () => 'Clinical & operational updates',
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              unreadAsync.maybeWhen(
                data: (count) => count > 0
                    ? TextButton(
                        onPressed: _markAllAsRead,
                        child: const Text('Mark all read'),
                      )
                    : const SizedBox.shrink(),
                orElse: () => const SizedBox.shrink(),
              ),
            ],
          ),
        ),

        // Unread summary bar
        unreadAsync.maybeWhen(
          data: (count) {
            if (count == 0) return const SizedBox.shrink();
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.25),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.markunread_rounded,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '$count unread notification${count == 1 ? '' : 's'}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            );
          },
          orElse: () => const SizedBox.shrink(),
        ),

        // Notification list
        Expanded(
          child: AsyncValueWidget<List<Map<String, dynamic>>>(
            value: notificationsAsync,
            data: (notifications) {
              if (notifications.isEmpty) {
                return const EmptyState(
                  title: 'No notifications',
                  subtitle:
                      'You are all caught up. Clinical, approval, and export alerts appear here.',
                  icon: Icons.notifications_off_outlined,
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(notificationListProvider);
                  ref.invalidate(unreadCountProvider);
                },
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 32),
                  itemCount: notifications.length,
                  itemBuilder: (context, index) {
                    final n = notifications[index];
                    final id = n['id'] as String? ?? '';
                    final isRead = n['is_read'] as bool? ?? false;
                    final createdAt = n['created_at'] as String?;

                    return NotificationTile(
                      title: n['title'] as String? ?? '',
                      body: n['body'] as String? ?? '',
                      isRead: isRead,
                      createdAt: createdAt != null
                          ? DateTime.tryParse(createdAt)
                          : null,
                      referenceType: n['reference_type'] as String?,
                      onTap: () {
                        if (!isRead) _markAsRead(id);
                        _handleNotificationTap(
                          n['reference_type'] as String?,
                          n['reference_id'] as String?,
                        );
                      },
                      onDismiss: () => _deleteNotification(id),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _markAsRead(String id) async {
    await ref.read(notificationRepositoryProvider).markAsRead(id);
    ref.invalidate(notificationListProvider);
    ref.invalidate(unreadCountProvider);
  }

  Future<void> _markAllAsRead() async {
    await ref.read(notificationRepositoryProvider).markAllAsRead();
    ref.invalidate(notificationListProvider);
    ref.invalidate(unreadCountProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All notifications marked as read'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _deleteNotification(String id) async {
    await ref.read(notificationRepositoryProvider).deleteNotification(id);
    ref.invalidate(notificationListProvider);
    ref.invalidate(unreadCountProvider);
  }

  void _handleNotificationTap(String? type, String? referenceId) {
    final normalized = (type ?? '').toUpperCase();
    switch (normalized) {
      case 'APPROVAL':
        if (referenceId != null && referenceId.isNotEmpty) {
          context.push(ApprovalRoutes.approvalDetail(referenceId));
        } else {
          context.go(AppRoutes.approvals);
        }
      case 'PATIENT':
        if (referenceId != null && referenceId.isNotEmpty) {
          context.push(PatientRoutes.detailPath(referenceId));
        } else {
          context.go(AppRoutes.patients);
        }
      case 'TREATMENT':
        if (referenceId != null && referenceId.isNotEmpty) {
          context.push(ClinicalRoutes.treatmentDetail(referenceId));
        } else {
          context.go(AppRoutes.treatments);
        }
      case 'HOSPITAL':
        if (referenceId != null && referenceId.isNotEmpty) {
          context.push(HospitalRoutes.detailPath(referenceId));
        } else {
          context.go(AppRoutes.hospitals);
        }
      case 'FOLLOWUP':
        context.go(
          referenceId != null && referenceId.isNotEmpty
              ? '${AppRoutes.followups}?patientId=$referenceId'
              : AppRoutes.followups,
        );
      case 'CHAT':
      case 'MESSAGE':
        context.go(AppRoutes.staffChat);
      case 'PAYMENT':
        context.go(AppRoutes.payments);
      case 'DOCUMENT':
      case 'EXPORT':
        context.go(AppRoutes.documentStudio);
      default:
        context.go(AppRoutes.dashboard);
    }
  }
}
