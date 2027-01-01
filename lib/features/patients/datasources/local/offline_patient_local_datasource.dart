/// Offline-first in-memory fallback implementation of [PatientLocalDatasource].
///
/// Used automatically when PowerSync SQLite has not yet synced or when running
/// disconnected/before database migrations are applied.
library;

import 'package:helpster_care/features/patients/datasources/local/patient_local_datasource.dart';
import 'package:helpster_care/features/patients/models/patient_filter.dart';
import 'package:helpster_care/shared/models/models.dart';

class OfflinePatientLocalDatasource implements PatientLocalDatasource {
  OfflinePatientLocalDatasource();

  final List<Patient> _patients = <Patient>[];
  final Map<String, List<PatientContact>> _contacts = {};
  final Map<String, List<PatientAddress>> _addresses = {};
  final Map<String, List<PatientGuardian>> _guardians = {};
  final Map<String, List<PatientAssignment>> _assignments = {};
  final Map<String, List<PatientStatusHistory>> _history = {};
  final Map<String, List<PatientNote>> _notes = {};

  @override
  Future<List<Patient>> getPatients({PatientFilter? filter}) async {
    var list = _patients.where((p) => !p.isDeleted).toList();
    if (filter != null) {
      final q = filter.searchQuery?.trim().toLowerCase();
      if (q != null && q.isNotEmpty) {
        list = list
            .where(
              (p) =>
                  p.fullName.toLowerCase().contains(q) ||
                  p.patientId.toLowerCase().contains(q) ||
                  (p.nationalId?.toLowerCase().contains(q) ?? false),
            )
            .toList();
      }
      if (filter.statusFilter.isNotEmpty) {
        list = list
            .where((p) => filter.statusFilter.contains(p.status))
            .toList();
      }
    }
    list.sort((a, b) => filter?.ascending == true
        ? a.createdAt.compareTo(b.createdAt)
        : b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<Patient?> getPatientById(String id) async {
    for (final p in _patients) {
      if (p.id == id && !p.isDeleted) return p;
    }
    return null;
  }

  @override
  Future<void> insertPatient(Patient patient) async {
    _patients.insert(0, patient);
  }

  @override
  Future<void> updatePatient(Patient patient) async {
    final idx = _patients.indexWhere((p) => p.id == patient.id);
    if (idx >= 0) {
      _patients[idx] = patient;
    } else {
      _patients.insert(0, patient);
    }
  }

  @override
  Future<void> deletePatient(String id) async {
    final idx = _patients.indexWhere((p) => p.id == id);
    if (idx >= 0) {
      _patients[idx] = _patients[idx].copyWith(
        isDeleted: true,
        deletedAt: DateTime.now(),
      );
    }
  }

  @override
  Future<List<PatientContact>> getContacts(String patientId) async =>
      List<PatientContact>.from(_contacts[patientId] ?? const []);

  @override
  Future<void> insertContact(PatientContact contact) async {
    _contacts.putIfAbsent(contact.patientId, () => []).add(contact);
  }

  @override
  Future<void> updateContact(PatientContact contact) async {
    final list = _contacts.putIfAbsent(contact.patientId, () => []);
    final idx = list.indexWhere((c) => c.id == contact.id);
    if (idx >= 0) {
      list[idx] = contact;
    } else {
      list.add(contact);
    }
  }

  @override
  Future<void> deleteContact(String id) async {
    for (final list in _contacts.values) {
      list.removeWhere((c) => c.id == id);
    }
  }

  @override
  Future<List<PatientAddress>> getAddresses(String patientId) async =>
      List<PatientAddress>.from(_addresses[patientId] ?? const []);

  @override
  Future<void> insertAddress(PatientAddress address) async {
    _addresses.putIfAbsent(address.patientId, () => []).add(address);
  }

  @override
  Future<void> updateAddress(PatientAddress address) async {
    final list = _addresses.putIfAbsent(address.patientId, () => []);
    final idx = list.indexWhere((a) => a.id == address.id);
    if (idx >= 0) {
      list[idx] = address;
    } else {
      list.add(address);
    }
  }

  @override
  Future<void> deleteAddress(String id) async {
    for (final list in _addresses.values) {
      list.removeWhere((a) => a.id == id);
    }
  }

  @override
  Future<List<PatientGuardian>> getGuardians(String patientId) async =>
      List<PatientGuardian>.from(_guardians[patientId] ?? const []);

  @override
  Future<void> insertGuardian(PatientGuardian guardian) async {
    _guardians.putIfAbsent(guardian.patientId, () => []).add(guardian);
  }

  @override
  Future<void> updateGuardian(PatientGuardian guardian) async {
    final list = _guardians.putIfAbsent(guardian.patientId, () => []);
    final idx = list.indexWhere((g) => g.id == guardian.id);
    if (idx >= 0) {
      list[idx] = guardian;
    } else {
      list.add(guardian);
    }
  }

  @override
  Future<void> deleteGuardian(String id) async {
    for (final list in _guardians.values) {
      list.removeWhere((g) => g.id == id);
    }
  }

  @override
  Future<List<PatientAssignment>> getAssignments(String patientId) async =>
      List<PatientAssignment>.from(_assignments[patientId] ?? const []);

  @override
  Future<void> insertAssignment(PatientAssignment assignment) async {
    _assignments.putIfAbsent(assignment.patientId, () => []).add(assignment);
  }

  @override
  Future<List<PatientStatusHistory>> getStatusHistory(String patientId) async =>
      List<PatientStatusHistory>.from(_history[patientId] ?? const []);

  @override
  Future<void> insertStatusHistory(PatientStatusHistory entry) async {
    _history.putIfAbsent(entry.patientId, () => []).insert(0, entry);
  }

  @override
  Future<List<PatientNote>> getNotes(String patientId) async =>
      List<PatientNote>.from(_notes[patientId] ?? const []);

  @override
  Future<void> insertNote(PatientNote note) async {
    _notes.putIfAbsent(note.patientId, () => []).insert(0, note);
  }
}
