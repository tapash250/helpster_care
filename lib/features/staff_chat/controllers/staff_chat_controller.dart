/// Hospital-scoped Staff Chat models & Riverpod 3 controller (AGENTS.md §6D).
///
/// Enforces strict hospital isolation: except `SUPER_ADMIN`, hospital staff can
/// ONLY view/message colleagues and threads belonging to their assigned hospital.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:helpster_care/core/services/edge_function_service.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';

enum ChatThreadType { direct, group, crossHospital }

@immutable
class HospitalStaffMember {
  const HospitalStaffMember({
    required this.id,
    required this.hospitalId,
    required this.fullName,
    required this.roleLabel,
    required this.department,
    this.isOnline = true,
  });

  final String id;
  final String hospitalId;
  final String fullName;
  final String roleLabel;
  final String department;
  final bool isOnline;
}

@immutable
class StaffChatMessage {
  const StaffChatMessage({
    required this.id,
    required this.threadId,
    required this.hospitalId,
    required this.senderName,
    required this.body,
    required this.timestamp,
    this.isMine = false,
    this.patientRefCode,
    this.queuedOffline = false,
  });

  final String id;
  final String threadId;
  final String hospitalId;
  final String senderName;
  final String body;
  final String timestamp;
  final bool isMine;
  final String? patientRefCode;
  final bool queuedOffline;
}

@immutable
class StaffChatThread {
  const StaffChatThread({
    required this.id,
    required this.hospitalId,
    required this.type,
    required this.title,
    required this.memberNames,
    required this.lastMessagePreview,
    required this.lastUpdated,
    this.unreadCount = 0,
  });

  final String id;
  final String hospitalId;
  final ChatThreadType type;
  final String title;
  final List<String> memberNames;
  final String lastMessagePreview;
  final String lastUpdated;
  final int unreadCount;

  StaffChatThread copyWith({
    String? lastMessagePreview,
    String? lastUpdated,
    int? unreadCount,
  }) {
    return StaffChatThread(
      id: id,
      hospitalId: hospitalId,
      type: type,
      title: title,
      memberNames: memberNames,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}

@immutable
class StaffChatState {
  const StaffChatState({
    required this.staffDirectory,
    required this.threads,
    required this.messagesByThread,
    this.activeThreadId,
  });

  final List<HospitalStaffMember> staffDirectory;
  final List<StaffChatThread> threads;
  final Map<String, List<StaffChatMessage>> messagesByThread;
  final String? activeThreadId;

  StaffChatState copyWith({
    List<HospitalStaffMember>? staffDirectory,
    List<StaffChatThread>? threads,
    Map<String, List<StaffChatMessage>>? messagesByThread,
    String? activeThreadId,
    bool clearActiveThread = false,
  }) {
    return StaffChatState(
      staffDirectory: staffDirectory ?? this.staffDirectory,
      threads: threads ?? this.threads,
      messagesByThread: messagesByThread ?? this.messagesByThread,
      activeThreadId: clearActiveThread
          ? null
          : (activeThreadId ?? this.activeThreadId),
    );
  }
}

class StaffChatController extends Notifier<StaffChatState> {
  static const List<HospitalStaffMember> _seedStaff = <HospitalStaffMember>[
    HospitalStaffMember(
      id: 'st-1',
      hospitalId: 'hosp-dhaka-01',
      fullName: 'Dr. Tapash Paul',
      roleLabel: 'Chief Surgeon',
      department: 'Surgery',
    ),
    HospitalStaffMember(
      id: 'st-2',
      hospitalId: 'hosp-dhaka-01',
      fullName: 'Dr. Farhana Rahman',
      roleLabel: 'Pediatric Cardiologist',
      department: 'Pediatrics',
    ),
    HospitalStaffMember(
      id: 'st-3',
      hospitalId: 'hosp-dhaka-01',
      fullName: 'Nusrat Amin',
      roleLabel: 'Case Manager',
      department: 'Charity Desk',
    ),
    HospitalStaffMember(
      id: 'st-4',
      hospitalId: 'hosp-dhaka-01',
      fullName: 'Zahidul Islam',
      roleLabel: 'Hospital Admin',
      department: 'Operations',
    ),
    HospitalStaffMember(
      id: 'st-5',
      hospitalId: 'hosp-ctg-02',
      fullName: 'Dr. Kamrul Hasan',
      roleLabel: 'Orthopedic Surgeon',
      department: 'Orthopedics',
    ),
    HospitalStaffMember(
      id: 'st-6',
      hospitalId: 'hosp-ctg-02',
      fullName: 'Tanvir Ahmed',
      roleLabel: 'Field Officer',
      department: 'Outreach',
    ),
    HospitalStaffMember(
      id: 'st-7',
      hospitalId: 'hosp-sylhet-03',
      fullName: 'Dr. Nusrat Jahan',
      roleLabel: 'Internal Medicine',
      department: 'Medicine',
    ),
  ];

  @override
  StaffChatState build() {
    const seedThreads = <StaffChatThread>[
      StaffChatThread(
        id: 'thr-dhaka-grp',
        hospitalId: 'hosp-dhaka-01',
        type: ChatThreadType.group,
        title: 'DMCH Surgical & Charity Rounds',
        memberNames: <String>[
          'Dr. Tapash Paul',
          'Dr. Farhana Rahman',
          'Nusrat Amin',
          'Zahidul Islam',
        ],
        lastMessagePreview: 'OT-1 pre-op labs cleared for PAT-2026-000101.',
        lastUpdated: '10:25',
        unreadCount: 2,
      ),
      StaffChatThread(
        id: 'thr-dhaka-dm',
        hospitalId: 'hosp-dhaka-01',
        type: ChatThreadType.direct,
        title: 'Dr. Farhana Rahman',
        memberNames: <String>['Dr. Tapash Paul', 'Dr. Farhana Rahman'],
        lastMessagePreview:
            'Pediatric ICU Bed 2 reserved for evening admission.',
        lastUpdated: '09:50',
        unreadCount: 1,
      ),
      StaffChatThread(
        id: 'thr-ctg-grp',
        hospitalId: 'hosp-ctg-02',
        type: ChatThreadType.group,
        title: 'CMCH Ortho & Field Intake',
        memberNames: <String>['Dr. Kamrul Hasan', 'Tanvir Ahmed'],
        lastMessagePreview: 'X-Ray uploaded for PAT-2026-000108.',
        lastUpdated: 'Yesterday',
        unreadCount: 0,
      ),
    ];

    const seedMessages = <String, List<StaffChatMessage>>{
      'thr-dhaka-grp': <StaffChatMessage>[
        StaffChatMessage(
          id: 'm-1',
          threadId: 'thr-dhaka-grp',
          hospitalId: 'hosp-dhaka-01',
          senderName: 'Nusrat Amin',
          body: 'Charity grant approved. Please confirm OT-1 readiness for morning list.',
          timestamp: '10:12',
          patientRefCode: 'PAT-2026-000101',
        ),
        StaffChatMessage(
          id: 'm-2',
          threadId: 'thr-dhaka-grp',
          hospitalId: 'hosp-dhaka-01',
          senderName: 'Dr. Farhana Rahman',
          body: 'OT-1 pre-op labs cleared for PAT-2026-000101.',
          timestamp: '10:25',
          patientRefCode: 'PAT-2026-000101',
        ),
      ],
      'thr-dhaka-dm': <StaffChatMessage>[
        StaffChatMessage(
          id: 'm-3',
          threadId: 'thr-dhaka-dm',
          hospitalId: 'hosp-dhaka-01',
          senderName: 'Dr. Farhana Rahman',
          body: 'Pediatric ICU Bed 2 reserved for evening admission.',
          timestamp: '09:50',
        ),
      ],
      'thr-ctg-grp': <StaffChatMessage>[
        StaffChatMessage(
          id: 'm-4',
          threadId: 'thr-ctg-grp',
          hospitalId: 'hosp-ctg-02',
          senderName: 'Tanvir Ahmed',
          body: 'X-Ray uploaded for PAT-2026-000108.',
          timestamp: 'Yesterday',
          patientRefCode: 'PAT-2026-000108',
        ),
      ],
    };

    return const StaffChatState(
      staffDirectory: _seedStaff,
      threads: seedThreads,
      messagesByThread: seedMessages,
    );
  }

  /// Strictly enforces hospital isolation (RLS mirror).
  List<StaffChatThread> getScopedThreads() {
    final ctx = ref.read(appContextProvider);
    if (ctx.isSuperAdmin) return state.threads;
    return state.threads
        .where(
          (t) =>
              t.hospitalId == ctx.activeHospitalId &&
              t.type != ChatThreadType.crossHospital,
        )
        .toList();
  }

  /// Strictly enforces hospital isolation on the colleague directory.
  List<HospitalStaffMember> getScopedStaffDirectory() {
    final ctx = ref.read(appContextProvider);
    if (ctx.isSuperAdmin) return state.staffDirectory;
    return state.staffDirectory
        .where((s) => s.hospitalId == ctx.activeHospitalId)
        .toList();
  }

  void openThread(String threadId) {
    final ctx = ref.read(appContextProvider);
    final match = state.threads.where((t) => t.id == threadId).toList();
    if (match.isEmpty) return;
    if (!ctx.isSuperAdmin && match.first.hospitalId != ctx.activeHospitalId) {
      throw StateError(
        'Hospital RLS Isolation: cannot open another hospital chat thread.',
      );
    }

    final cleared = state.threads.map((t) {
      if (t.id != threadId) return t;
      return t.copyWith(unreadCount: 0);
    }).toList();
    state = state.copyWith(threads: cleared, activeThreadId: threadId);
  }

  void closeThread() {
    state = state.copyWith(clearActiveThread: true);
  }

  StaffChatThread startOrOpenDirectChat(HospitalStaffMember colleague) {
    final ctx = ref.read(appContextProvider);
    if (!ctx.isSuperAdmin && colleague.hospitalId != ctx.activeHospitalId) {
      throw StateError(
        'Hospital RLS Isolation: cannot message staff outside your assigned hospital.',
      );
    }

    final existing = state.threads.where(
      (t) =>
          t.type == ChatThreadType.direct &&
          t.hospitalId == colleague.hospitalId &&
          t.title == colleague.fullName,
    );
    if (existing.isNotEmpty) {
      openThread(existing.first.id);
      return existing.first;
    }

    final newThread = StaffChatThread(
      id: 'thr-dm-${DateTime.now().millisecondsSinceEpoch}',
      hospitalId: colleague.hospitalId,
      type: ChatThreadType.direct,
      title: colleague.fullName,
      memberNames: <String>['You', colleague.fullName],
      lastMessagePreview: 'Direct hospital chat started.',
      lastUpdated: 'Just now',
    );
    state = state.copyWith(
      threads: <StaffChatThread>[newThread, ...state.threads],
      messagesByThread: <String, List<StaffChatMessage>>{
        ...state.messagesByThread,
        newThread.id: <StaffChatMessage>[],
      },
      activeThreadId: newThread.id,
    );
    return newThread;
  }

  StaffChatThread createHospitalGroup({
    required String title,
    required List<String> memberNames,
  }) {
    final ctx = ref.read(appContextProvider);
    final newThread = StaffChatThread(
      id: 'thr-grp-${DateTime.now().millisecondsSinceEpoch}',
      hospitalId: ctx.activeHospitalId,
      type: ChatThreadType.group,
      title: title.trim(),
      memberNames: memberNames,
      lastMessagePreview:
          'Hospital group created (${memberNames.length} staff).',
      lastUpdated: 'Just now',
    );
    state = state.copyWith(
      threads: <StaffChatThread>[newThread, ...state.threads],
      messagesByThread: <String, List<StaffChatMessage>>{
        ...state.messagesByThread,
        newThread.id: <StaffChatMessage>[],
      },
      activeThreadId: newThread.id,
    );
    return newThread;
  }

  Future<void> sendMessage({
    required String threadId,
    required String body,
    String? patientRefCode,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return;

    final ctx = ref.read(appContextProvider);
    final thread = state.threads.firstWhere((t) => t.id == threadId);
    if (!ctx.isSuperAdmin && thread.hospitalId != ctx.activeHospitalId) {
      throw StateError(
        'Hospital RLS Isolation: cannot send message to another hospital thread.',
      );
    }

    final msg = StaffChatMessage(
      id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
      threadId: threadId,
      hospitalId: thread.hospitalId,
      senderName: 'You (${ctx.activeRoleCode})',
      body: trimmed,
      timestamp: 'Just now',
      isMine: true,
      patientRefCode: patientRefCode,
      queuedOffline: ctx.isOffline,
    );

    final existingMsgs =
        state.messagesByThread[threadId] ?? <StaffChatMessage>[];
    final nextMap = <String, List<StaffChatMessage>>{
      ...state.messagesByThread,
      threadId: <StaffChatMessage>[...existingMsgs, msg],
    };
    final nextThreads = state.threads.map((t) {
      if (t.id != threadId) return t;
      return t.copyWith(lastMessagePreview: trimmed, lastUpdated: 'Just now');
    }).toList();

    state = state.copyWith(threads: nextThreads, messagesByThread: nextMap);

    if (ctx.isOffline) {
      ref.read(appContextProvider.notifier).incrementPendingSync();
    } else {
      await ref
          .read(edgeFunctionServiceProvider)
          .invoke(
            'staff-chat-send',
            body: <String, dynamic>{
              'thread_id': threadId,
              'body': trimmed,
              'patient_ref_id': patientRefCode,
            },
          );
    }
  }
}

final staffChatProvider = NotifierProvider<StaffChatController, StaffChatState>(
  StaffChatController.new,
);
