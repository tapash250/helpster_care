/// Controller for viewing a single patient's detail.
///
/// Manages loading the full patient record plus all related data (contacts,
/// addresses, guardians, assignments, status history, notes).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:helpster_care/features/patients/providers/patient_list_provider.dart';
import 'package:helpster_care/shared/models/patient.dart';

/// Aggregate data for the patient detail screen.
class PatientDetailData {
  const PatientDetailData({
    required this.patient,
    this.contacts = const <PatientContact>[],
    this.addresses = const <PatientAddress>[],
    this.guardians = const <PatientGuardian>[],
    this.assignments = const <PatientAssignment>[],
    this.statusHistory = const <PatientStatusHistory>[],
    this.notes = const <PatientNote>[],
  });

  final Patient patient;
  final List<PatientContact> contacts;
  final List<PatientAddress> addresses;
  final List<PatientGuardian> guardians;
  final List<PatientAssignment> assignments;
  final List<PatientStatusHistory> statusHistory;
  final List<PatientNote> notes;
}

/// Riverpod 3 family AsyncNotifier that loads full detail for a single patient.
class PatientDetailController extends AsyncNotifier<PatientDetailData> {
  PatientDetailController(this.arg);

  final String arg;

  @override
  Future<PatientDetailData> build() async {
    final repo = ref.watch(patientRepositoryProvider);
    final patient = await repo.getPatientById(arg);

    if (patient == null) {
      throw StateError('Patient not found: $arg');
    }

    final contacts = await repo.getContacts(arg);
    final addresses = await repo.getAddresses(arg);
    final guardians = await repo.getGuardians(arg);
    final assignments = await repo.getAssignments(arg);
    final statusHistory = await repo.getStatusHistory(arg);
    final notes = await repo.getNotes(arg);

    return PatientDetailData(
      patient: patient,
      contacts: contacts,
      addresses: addresses,
      guardians: guardians,
      assignments: assignments,
      statusHistory: statusHistory,
      notes: notes,
    );
  }

  /// Refresh the detail data.
  Future<void> refresh() async => ref.invalidateSelf();
}

/// Family provider for patient detail by id.
final patientDetailControllerProvider = AsyncNotifierProvider.family<
    PatientDetailController, PatientDetailData, String>(
  PatientDetailController.new,
);

/// Convenience provider that returns the raw [Patient] from the detail.
final patientDetailProvider =
    Provider.family<AsyncValue<Patient?>, String>((ref, id) {
  final detail = ref.watch(patientDetailControllerProvider(id));
  return detail.whenData((PatientDetailData d) => d.patient);
});
