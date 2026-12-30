import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:helpster_care/app/theme/radius.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/features/staff_chat/controllers/staff_chat_controller.dart';
import 'package:helpster_care/shared/widgets/permission_gate.dart';

/// Hospital-Scoped Staff Chat Screen (1:1 Direct Chats, Group Channels & Staff Directory).
class StaffChatScreen extends ConsumerStatefulWidget {
  const StaffChatScreen({super.key});

  @override
  ConsumerState<StaffChatScreen> createState() => _StaffChatScreenState();
}

class _StaffChatScreenState extends ConsumerState<StaffChatScreen> {
  int _segment = 0; // 0 = All Chats, 1 = Groups, 2 = Hospital Staff
  final TextEditingController _composerCtrl = TextEditingController();
  bool _attachPatientRef = false;

  @override
  void dispose() {
    _composerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(staffChatProvider);
    final appCtx = ref.watch(appContextProvider);
    final ctrl = ref.read(staffChatProvider.notifier);
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;

    // Active conversation thread view
    if (chatState.activeThreadId != null) {
      final activeThread = chatState.threads.firstWhere(
        (t) => t.id == chatState.activeThreadId,
      );
      final messages =
          chatState.messagesByThread[activeThread.id] ?? <StaffChatMessage>[];

      return PermissionGate(
        permission: 'chat.view',
        child: Column(
          children: [
            Material(
              color: theme.colorScheme.surfaceContainerLow,
              child: ListTile(
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: ctrl.closeThread,
                ),
                title: Text(
                  activeThread.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '${activeThread.memberNames.length} members • Hospital RLS Isolated',
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(AppSpacing.md),
                itemCount: messages.length,
                itemBuilder: (context, idx) {
                  final m = messages[idx];
                  return Align(
                    alignment: m.isMine
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      constraints: const BoxConstraints(maxWidth: 320),
                      decoration: BoxDecoration(
                        color: m.isMine
                            ? theme.colorScheme.primaryContainer
                            : theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${m.senderName} • ${m.timestamp}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (m.patientRefCode != null) ...[
                            const SizedBox(height: 4),
                            Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text('Case ${m.patientRefCode}'),
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(m.body),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('PAT Ref'),
                    selected: _attachPatientRef,
                    onSelected: (v) => setState(() => _attachPatientRef = v),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: TextField(
                      controller: _composerCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Message hospital colleagues...',
                        isDense: true,
                      ),
                      onSubmitted: (_) => _send(activeThread.id),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  IconButton.filled(
                    onPressed: () => _send(activeThread.id),
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final scopedThreads = ctrl.getScopedThreads();
    final filteredThreads = _segment == 1
        ? scopedThreads.where((t) => t.type == ChatThreadType.group).toList()
        : scopedThreads;
    final staff = ctrl.getScopedStaffDirectory();

    return PermissionGate(
      permission: 'chat.view',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.verified_user_rounded,
                  size: 18,
                  color: semantic.success,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    appCtx.isSuperAdmin
                        ? 'Super Admin Global Staff Channels'
                        : '${appCtx.activeHospital.name} — Hospital-Isolated Chat (RLS)',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: semantic.success,
                    ),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _showNewGroupDialog(context),
                  icon: const Icon(Icons.group_add_rounded, size: 18),
                  label: const Text('New Group'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: SegmentedButton<int>(
              segments: const <ButtonSegment<int>>[
                ButtonSegment(value: 0, label: Text('All Chats')),
                ButtonSegment(value: 1, label: Text('Groups')),
                ButtonSegment(value: 2, label: Text('Staff Directory')),
              ],
              selected: <int>{_segment},
              onSelectionChanged: (s) => setState(() => _segment = s.first),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: _segment == 2
                ? ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: staff.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (context, idx) {
                      final member = staff[idx];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Text(member.fullName.substring(0, 1)),
                          ),
                          title: Text(member.fullName),
                          subtitle: Text(
                            '${member.roleLabel} • ${member.department}',
                          ),
                          trailing: FilledButton.tonal(
                            onPressed: () => ctrl.startOrOpenDirectChat(member),
                            child: const Text('Message'),
                          ),
                        ),
                      );
                    },
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: filteredThreads.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (context, idx) {
                      final thr = filteredThreads[idx];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: thr.type == ChatThreadType.group
                                ? theme.colorScheme.primaryContainer
                                : theme.colorScheme.secondaryContainer,
                            child: Icon(
                              thr.type == ChatThreadType.group
                                  ? Icons.groups_rounded
                                  : Icons.person_rounded,
                            ),
                          ),
                          title: Text(
                            thr.title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            thr.lastMessagePreview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                thr.lastUpdated,
                                style: theme.textTheme.labelSmall,
                              ),
                              if (thr.unreadCount > 0)
                                Badge(label: Text('${thr.unreadCount}')),
                            ],
                          ),
                          onTap: () => ctrl.openThread(thr.id),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _send(String threadId) async {
    final text = _composerCtrl.text;
    if (text.trim().isEmpty) return;
    _composerCtrl.clear();
    await ref
        .read(staffChatProvider.notifier)
        .sendMessage(
          threadId: threadId,
          body: text,
          patientRefCode: _attachPatientRef ? 'PAT-2026-000101' : null,
        );
  }

  void _showNewGroupDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final colleagues = ref
        .read(staffChatProvider.notifier)
        .getScopedStaffDirectory();
    showDialog<void>(
      context: context,
      builder: (dlgCtx) {
        return AlertDialog(
          title: const Text('Create Hospital Group Chat'),
          content: TextField(
            controller: nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Group Name',
              hintText: 'e.g. Ward B Night Shift Handover',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dlgCtx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isNotEmpty) {
                  ref
                      .read(staffChatProvider.notifier)
                      .createHospitalGroup(
                        title: nameCtrl.text.trim(),
                        memberNames: colleagues.map((c) => c.fullName).toList(),
                      );
                }
                Navigator.of(dlgCtx).pop();
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    );
  }
}
