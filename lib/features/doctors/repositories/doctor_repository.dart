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
  static const List<DoctorProfile> _seed = <DoctorProfile>[
    DoctorProfile(
      id: 'doc-01',
      hospitalId: 'hosp-dhaka-01',
      fullName: 'Dr. Tapash Paul',
      bmdcRegNo: 'BMDC-A-54821',
      specialty: 'General & Laparoscopic Surgery',
      qualification: 'MBBS, FCPS (Surgery)',
      department: 'Surgery',
      activePatients: 14,
    ),
    DoctorProfile(
      id: 'doc-02',
      hospitalId: 'hosp-dhaka-01',
      fullName: 'Dr. Farhana Rahman',
      bmdcRegNo: 'BMDC-A-61204',
      specialty: 'Pediatric Cardiology',
      qualification: 'MBBS, MD (Pediatrics)',
      department: 'Pediatrics',
      activePatients: 11,
    ),
    DoctorProfile(
      id: 'doc-03',
      hospitalId: 'hosp-ctg-02',
      fullName: 'Dr. Kamrul Hasan',
      bmdcRegNo: 'BMDC-A-49312',
      specialty: 'Orthopedic Trauma',
      qualification: 'MBBS, MS (Ortho)',
      department: 'Orthopedics',
      activePatients: 9,
    ),
    DoctorProfile(
      id: 'doc-04',
      hospitalId: 'hosp-sylhet-03',
      fullName: 'Dr. Nusrat Jahan',
      bmdcRegNo: 'BMDC-A-67910',
      specialty: 'Internal Medicine',
      qualification: 'MBBS, FCPS (Medicine)',
      department: 'Medicine',
      activePatients: 8,
    ),
  ];

  List<DoctorProfile> getScopedDoctors({
    required String hospitalId,
    required bool isSuperAdmin,
    String query = '',
  }) {
    final q = query.trim().toLowerCase();
    return _seed.where((d) {
      if (!isSuperAdmin && d.hospitalId != hospitalId) return false;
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
