import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/approval_filter.dart';

/// Repository for approval operations via Supabase with offline-first fallback.
class ApprovalRepository {
  ApprovalRepository({SupabaseClient? supabaseClient})
      : _client = supabaseClient;

  final SupabaseClient? _client;

  final List<Map<String, dynamic>> _offlineApprovals = <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 'appr-offline-1',
      'patient_id': 'pat-offline-1',
      'current_state': 'UNDER_REVIEW',
      'priority': 'URGENT',
      'requested_amount': 85000,
      'notes': 'Pediatric atrial septal defect closure charity grant',
      'created_at': DateTime.now().subtract(const Duration(hours: 6)).toIso8601String(),
      'patients': <String, dynamic>{
        'full_name': 'Rahima Begum',
        'patient_id': 'PAT-2026-000142',
      },
      'approval_history': <Map<String, dynamic>>[],
    },
    <String, dynamic>{
      'id': 'appr-offline-2',
      'patient_id': 'pat-offline-3',
      'current_state': 'APPROVED',
      'priority': 'HIGH',
      'requested_amount': 42000,
      'notes': 'Cleft palate reconstructive surgery — CMCH Pediatric Surgery',
      'created_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
      'patients': <String, dynamic>{
        'full_name': 'Fatema Akter',
        'patient_id': 'PAT-2026-000140',
      },
      'approval_history': <Map<String, dynamic>>[],
    },
  ];

  /// List approvals with optional filter.
  Future<List<Map<String, dynamic>>> listApprovals({
    ApprovalFilter? filter,
  }) async {
    final client = _client;
    if (client == null || client.auth.currentUser == null) {
      return _filterOffline(filter);
    }
    try {
      var query = client
          .from('approvals')
          .select('*, patients!inner(full_name, patient_id)');

      if (filter != null) {
        if (filter.searchQuery.isNotEmpty) {
          query = query.or(
            'patients.full_name.ilike.%${filter.searchQuery}%,'
            'patients.patient_id.ilike.%${filter.searchQuery}%',
          );
        }
        if (filter.states.isNotEmpty) {
          query = query.inFilter('current_state', filter.states);
        }
        if (filter.priority != null) {
          query = query.eq('priority', filter.priority!);
        }
        if (filter.patientId != null) {
          query = query.eq('patient_id', filter.patientId!);
        }
      }

      final response = await query.order('created_at', ascending: false);
      return response;
    } catch (_) {
      return _filterOffline(filter);
    }
  }

  List<Map<String, dynamic>> _filterOffline(ApprovalFilter? filter) {
    var list = List<Map<String, dynamic>>.from(_offlineApprovals);
    if (filter == null) return list;
    if (filter.searchQuery.isNotEmpty) {
      final q = filter.searchQuery.toLowerCase();
      list = list.where((row) {
        final p = row['patients'] as Map<String, dynamic>?;
        final name = (p?['full_name'] as String? ?? '').toLowerCase();
        final code = (p?['patient_id'] as String? ?? '').toLowerCase();
        return name.contains(q) || code.contains(q);
      }).toList();
    }
    if (filter.states.isNotEmpty) {
      list = list
          .where((row) => filter.states.contains(row['current_state']))
          .toList();
    }
    if (filter.priority != null) {
      list = list.where((row) => row['priority'] == filter.priority).toList();
    }
    if (filter.patientId != null) {
      list = list.where((row) => row['patient_id'] == filter.patientId).toList();
    }
    return list;
  }

  /// Get a single approval with history.
  Future<Map<String, dynamic>?> getApproval(String id) async {
    final client = _client;
    if (client != null && client.auth.currentUser != null) {
      try {
        final response = await client
            .from('approvals')
            .select('*, patients(full_name, patient_id), approval_history(*)')
            .eq('id', id)
            .maybeSingle();
        if (response != null) return response;
      } catch (_) {
        // Fall through to offline record.
      }
    }
    for (final row in _offlineApprovals) {
      if (row['id'] == id) return row;
    }
    return null;
  }

  /// Update approval state (approve, reject, submit, etc.).
  Future<void> updateApprovalState({
    required String approvalId,
    required String newState,
    String? notes,
  }) async {
    final client = _client;
    final data = <String, dynamic>{
      'current_state': newState,
      'updated_at': DateTime.now().toIso8601String(),
    };

    if (newState == 'APPROVED' || newState == 'REJECTED') {
      data['reviewed_by'] = client?.auth.currentUser?.id;
      data['decided_at'] = DateTime.now().toIso8601String();
      data['review_notes'] = notes;
    }

    if (client != null && client.auth.currentUser != null) {
      try {
        await client.from('approvals').update(data).eq('id', approvalId);
        return;
      } catch (_) {
        // Fall back to local offline mutation.
      }
    }
    final idx = _offlineApprovals.indexWhere((r) => r['id'] == approvalId);
    if (idx >= 0) {
      _offlineApprovals[idx] = <String, dynamic>{
        ..._offlineApprovals[idx],
        ...data,
      };
    }
  }

  /// Get approval history for a specific approval.
  Future<List<Map<String, dynamic>>> getApprovalHistory(
    String approvalId,
  ) async {
    final client = _client;
    if (client == null || client.auth.currentUser == null) return const [];
    try {
      final response = await client
          .from('approval_history')
          .select('*')
          .eq('approval_id', approvalId)
          .order('created_at', ascending: true);
      return response;
    } catch (_) {
      return const [];
    }
  }
}
