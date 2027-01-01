/// Doctor directory domain model & hospital-scoped repository (AGENTS.md §4).
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:helpster_care/core/services/tenant_context_provider.dart';

@immutable
class DoctorProfile {
  const DoctorProfile({
    required this.id,
    required this.hospitalId,
    required this.fullName,
    required this.bmdcRegNo,
    required this.specialty,
    required this.qualification,
    required this.department,
    required this.activePatients,
    this.isOnDuty = true,
  });

  final String id;
  final String hospitalId;
  final String fullName;
  final String bmdcRegNo;
  final String specialty;
  final String qualification;
  final String department;
  final int activePatients;
  final bool isOnDuty;
}

class DoctorRepository {
  final List<DoctorProfile> _doctors = <DoctorProfile>[];

  void setDoctors(List<DoctorProfile> doctors) {
    _doctors
      ..clear()
      ..addAll(doctors);
  }

  List<DoctorProfile> getScopedDoctors({
    required String hospitalId,
    required bool isSuperAdmin,
    String query = '',
  }) {
    final q = query.trim().toLowerCase();
    return _doctors.where((d) {
      if (!isSuperAdmin && hospitalId.isNotEmpty && d.hospitalId != hospitalId) {
        return false;
      }
      if (q.isEmpty) return true;
      return d.fullName.toLowerCase().contains(q) ||
          d.specialty.toLowerCase().contains(q) ||
          d.bmdcRegNo.toLowerCase().contains(q);
    }).toList();
  }
}

final doctorRepositoryProvider = Provider<DoctorRepository>((ref) {
  return DoctorRepository();
});

final scopedDoctorsProvider = Provider.family<List<DoctorProfile>, String>((
  ref,
  query,
) {
  final ctx = ref.watch(appContextProvider);
  final repo = ref.watch(doctorRepositoryProvider);
  return repo.getScopedDoctors(
    hospitalId: ctx.activeHospitalId,
    isSuperAdmin: ctx.isSuperAdmin,
    query: query,
  );
});
