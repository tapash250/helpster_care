import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/treatment_filter.dart';

/// Repository for all clinical operations (treatments, OT, follow-ups) with offline fallback.
class TreatmentRepository {
  TreatmentRepository({SupabaseClient? supabaseClient})
      : _client = supabaseClient;

  final SupabaseClient? _client;

  final List<Map<String, dynamic>> _offlineTreatments = <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 'trt-offline-1',
      'patient_id': 'pat-offline-1',
      'treatment_type': 'SURGICAL',
      'diagnosis': 'Atrial Septal Defect (Secundum)',
      'status': 'ACTIVE',
      'expected_outcome': 'Full recovery following closure',
      'created_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
      'patients': <String, dynamic>{
        'full_name': 'Rahima Begum',
        'patient_id': 'PAT-2026-000142',
      },
      'hospitals': <String, dynamic>{'name': 'Dhaka Medical College Hospital'},
    },
    <String, dynamic>{
      'id': 'trt-offline-2',
      'patient_id': 'pat-offline-2',
      'treatment_type': 'CONSERVATIVE',
      'diagnosis': 'Community-Acquired Pneumonia',
      'status': 'ACTIVE',
      'expected_outcome': '7-day IV/oral antibiotic course per Bangladesh STG',
      'created_at': DateTime.now().subtract(const Duration(days: 3)).toIso8601String(),
      'patients': <String, dynamic>{
        'full_name': 'Md. Karim Mia',
        'patient_id': 'PAT-2026-000141',
      },
      'hospitals': <String, dynamic>{'name': 'Dhaka Medical College Hospital'},
    },
  ];

  bool get _canCallRemote =>
      _client != null && _client.auth.currentUser != null;

  // ---- Treatments ----

  /// List treatments with optional filter.
  Future<List<Map<String, dynamic>>> listTreatments({
    TreatmentFilter? filter,
  }) async {
    if (!_canCallRemote) return List<Map<String, dynamic>>.from(_offlineTreatments);
    try {
      var query = _client!
          .from('treatments')
          .select('*, patients!inner(full_name, patient_id), hospitals!left(name)');

      if (filter != null) {
        if (filter.searchQuery.isNotEmpty) {
          query = query.or(
            'diagnosis.ilike.%${filter.searchQuery}%,'
            'expected_outcome.ilike.%${filter.searchQuery}%',
          );
        }
        if (filter.status.isNotEmpty) {
          query = query.inFilter('status', filter.status);
        }
        if (filter.treatmentType != null) {
          query = query.eq('treatment_type', filter.treatmentType!);
        }
        if (filter.patientId != null) {
          query = query.eq('patient_id', filter.patientId!);
        }
      }

      final response = await query.order('created_at', ascending: false);
      return response;
    } catch (_) {
      return List<Map<String, dynamic>>.from(_offlineTreatments);
    }
  }

  /// Get a single treatment with all relations.
  Future<Map<String, dynamic>?> getTreatment(String id) async {
    if (_canCallRemote) {
      try {
        final response = await _client!
            .from('treatments')
            .select('*, patients(*), hospitals(*), '
                'conservative_treatments(*), '
                'surgical_treatments(*), '
                'diagnoses(*), '
                'prescriptions(*)')
            .eq('id', id)
            .single()
            .maybeSingle();
        if (response != null) return response;
      } catch (_) {
        // Fall back to offline treatment.
      }
    }
    for (final t in _offlineTreatments) {
      if (t['id'] == id) return t;
    }
    return null;
  }

  /// Create a new treatment.
  Future<Map<String, dynamic>> createTreatment(
    Map<String, dynamic> data,
  ) async {
    if (_canCallRemote) {
      try {
        final response =
            await _client!.from('treatments').insert(data).select().single();
        return response;
      } catch (_) {
        // Queue locally offline.
      }
    }
    final local = <String, dynamic>{
      'id': 'trt-local-${DateTime.now().millisecondsSinceEpoch}',
      'created_at': DateTime.now().toIso8601String(),
      ...data,
    };
    _offlineTreatments.insert(0, local);
    return local;
  }

  /// Update an existing treatment.
  Future<Map<String, dynamic>> updateTreatment(
    String id,
    Map<String, dynamic> data,
  ) async {
    if (_canCallRemote) {
      try {
        final response = await _client!
            .from('treatments')
            .update(data)
            .eq('id', id)
            .select()
            .single();
        return response;
      } catch (_) {
        // Fall back locally.
      }
    }
    final updated = <String, dynamic>{'id': id, ...data};
    return updated;
  }

  // ---- Conservative Treatment ----

  Future<Map<String, dynamic>> createConservativeTreatment(
    Map<String, dynamic> data,
  ) async {
    if (_canCallRemote) {
      try {
        return await _client!
            .from('conservative_treatments')
            .insert(data)
            .select()
            .single();
      } catch (_) {}
    }
    return <String, dynamic>{'id': 'cons-${DateTime.now().millisecondsSinceEpoch}', ...data};
  }

  // ---- Surgical Treatment ----

  Future<Map<String, dynamic>> createSurgicalTreatment(
    Map<String, dynamic> data,
  ) async {
    if (_canCallRemote) {
      try {
        return await _client!
            .from('surgical_treatments')
            .insert(data)
            .select()
            .single();
      } catch (_) {}
    }
    return <String, dynamic>{'id': 'surg-${DateTime.now().millisecondsSinceEpoch}', ...data};
  }

  // ---- OT Schedules ----

  Future<List<Map<String, dynamic>>> listOTSchedules({
    String? hospitalId,
    String? status,
  }) async {
    if (!_canCallRemote) return const [];
    try {
      final now = DateTime.now().toIso8601String();
      var query = _client!
          .from('ot_schedules')
          .select(
            '*, patients(full_name, patient_id), operating_theatres!left(theatre_room)',
          )
          .gte('scheduled_end', now);

      if (hospitalId != null) {
        query = query.eq('operating_theatres.hospital_id', hospitalId);
      }
      if (status != null) {
        query = query.eq('status', status);
      }

      return await query.order('scheduled_start', ascending: true);
    } catch (_) {
      return const [];
    }
  }

  Future<Map<String, dynamic>> createOTSchedule(
    Map<String, dynamic> data,
  ) async {
    if (_canCallRemote) {
      try {
        return await _client!
            .from('ot_schedules')
            .insert(data)
            .select()
            .single();
      } catch (_) {}
    }
    return <String, dynamic>{'id': 'ot-${DateTime.now().millisecondsSinceEpoch}', ...data};
  }

  Future<void> updateOTScheduleStatus(
    String id,
    String status,
    Map<String, dynamic>? extra,
  ) async {
    if (!_canCallRemote) return;
    final data = <String, dynamic>{'status': status};
    if (status == 'IN_PROGRESS') {
      data['actual_start'] = DateTime.now().toIso8601String();
    } else if (status == 'COMPLETED') {
      data['actual_end'] = DateTime.now().toIso8601String();
    }
    if (extra != null) data.addAll(extra);
    try {
      await _client!.from('ot_schedules').update(data).eq('id', id);
    } catch (_) {}
  }

  // ---- Follow-ups ----

  Future<List<Map<String, dynamic>>> listFollowups(String patientId) async {
    if (!_canCallRemote) return const [];
    try {
      return await _client!
          .from('followups')
          .select('*, hospitals!left(name)')
          .eq('patient_id', patientId)
          .order('followup_date', ascending: true);
    } catch (_) {
      return const [];
    }
  }

  Future<Map<String, dynamic>> createFollowup(Map<String, dynamic> data) async {
    if (_canCallRemote) {
      try {
        return await _client!.from('followups').insert(data).select().single();
      } catch (_) {}
    }
    return <String, dynamic>{'id': 'fu-${DateTime.now().millisecondsSinceEpoch}', ...data};
  }

  Future<void> completeFollowup(
    String id,
    String outcome,
    DateTime? nextVisit,
  ) async {
    if (!_canCallRemote) return;
    final data = <String, dynamic>{
      'status': 'COMPLETED',
      'outcome': outcome,
    };
    if (nextVisit != null) data['next_visit'] = nextVisit.toIso8601String();
    try {
      await _client!.from('followups').update(data).eq('id', id);
    } catch (_) {}
  }

  // ---- Diagnoses ----

  Future<List<Map<String, dynamic>>> listDiagnoses(String patientId) async {
    if (!_canCallRemote) return const [];
    try {
      return await _client!
          .from('diagnoses')
          .select('*')
          .eq('patient_id', patientId)
          .order('diagnosed_at', ascending: false);
    } catch (_) {
      return const [];
    }
  }

  Future<Map<String, dynamic>> addDiagnosis(Map<String, dynamic> data) async {
    if (_canCallRemote) {
      try {
        return await _client!.from('diagnoses').insert(data).select().single();
      } catch (_) {}
    }
    return <String, dynamic>{'id': 'dx-${DateTime.now().millisecondsSinceEpoch}', ...data};
  }

  // ---- Prescriptions ----

  Future<List<Map<String, dynamic>>> listPrescriptions(String patientId) async {
    if (!_canCallRemote) return const [];
    try {
      return await _client!
          .from('prescriptions')
          .select('*')
          .eq('patient_id', patientId)
          .eq('is_active', true)
          .order('prescribed_at', ascending: false);
    } catch (_) {
      return const [];
    }
  }

  Future<Map<String, dynamic>> addPrescription(
    Map<String, dynamic> data,
  ) async {
    if (_canCallRemote) {
      try {
        return await _client!
            .from('prescriptions')
            .insert(data)
            .select()
            .single();
      } catch (_) {}
    }
    return <String, dynamic>{'id': 'rx-${DateTime.now().millisecondsSinceEpoch}', ...data};
  }
}
