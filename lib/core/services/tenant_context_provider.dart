/// Active tenant, hospital switcher, theme mode, locale (EN/BN), and offline
/// sync state for Helpster Care v2.0.0.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Represents an organization/charity tenant accessible to the signed-in user.
@immutable
class TenantOption {
  const TenantOption({
    required this.id,
    required this.slug,
    required this.name,
    this.aiQuotaMonthly = 10000,
    this.aiCallsUsed = 142,
    this.storageQuotaMb = 10240,
    this.storageUsedMb = 640,
  });

  final String id;
  final String slug;
  final String name;
  final int aiQuotaMonthly;
  final int aiCallsUsed;
  final int storageQuotaMb;
  final int storageUsedMb;
}

/// Represents a hospital facility the user can switch into (RLS-scoped).
@immutable
class HospitalOption {
  const HospitalOption({
    required this.id,
    required this.tenantId,
    required this.code,
    required this.name,
    required this.division,
    required this.totalBeds,
    required this.occupiedBeds,
    required this.openIcuBeds,
  });

  final String id;
  final String tenantId;
  final String code;
  final String name;
  final String division;
  final int totalBeds;
  final int occupiedBeds;
  final int openIcuBeds;

  int get availableBeds => (totalBeds - occupiedBeds).clamp(0, totalBeds);
  double get occupancyRate => totalBeds == 0 ? 0 : occupiedBeds / totalBeds;
}

/// Immutable application-wide workspace context state.
@immutable
class AppContextState {
  const AppContextState({
    required this.tenants,
    required this.activeTenantId,
    required this.hospitals,
    required this.activeHospitalId,
    required this.activeRoleCode,
    required this.grantedPermissions,
    this.themeMode = ThemeMode.system,
    this.locale = const Locale('en'),
    this.isOffline = false,
    this.pendingSyncCount = 0,
    this.biometricEnabled = false,
  });

  final List<TenantOption> tenants;
  final String activeTenantId;
  final List<HospitalOption> hospitals;
  final String activeHospitalId;
  final String activeRoleCode;
  final Set<String> grantedPermissions;
  final ThemeMode themeMode;
  final Locale locale;
  final bool isOffline;
  final int pendingSyncCount;
  final bool biometricEnabled;

  bool get isSuperAdmin => activeRoleCode == 'SUPER_ADMIN';
  bool get isBangla => locale.languageCode == 'bn';

  TenantOption get activeTenant => tenants.firstWhere(
    (t) => t.id == activeTenantId,
    orElse: () => tenants.first,
  );

  HospitalOption get activeHospital => hospitals.firstWhere(
    (h) => h.id == activeHospitalId,
    orElse: () => hospitals.first,
  );

  /// Only Super Admins may view hospitals outside their assigned scope.
  List<HospitalOption> get scopedHospitals => isSuperAdmin
      ? hospitals
      : hospitals.where((h) => h.id == activeHospitalId).toList();

  bool hasPermission(String code) =>
      isSuperAdmin || grantedPermissions.contains(code);

  AppContextState copyWith({
    List<TenantOption>? tenants,
    String? activeTenantId,
    List<HospitalOption>? hospitals,
    String? activeHospitalId,
    String? activeRoleCode,
    Set<String>? grantedPermissions,
    ThemeMode? themeMode,
    Locale? locale,
    bool? isOffline,
    int? pendingSyncCount,
    bool? biometricEnabled,
  }) {
    return AppContextState(
      tenants: tenants ?? this.tenants,
      activeTenantId: activeTenantId ?? this.activeTenantId,
      hospitals: hospitals ?? this.hospitals,
      activeHospitalId: activeHospitalId ?? this.activeHospitalId,
      activeRoleCode: activeRoleCode ?? this.activeRoleCode,
      grantedPermissions: grantedPermissions ?? this.grantedPermissions,
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
      isOffline: isOffline ?? this.isOffline,
      pendingSyncCount: pendingSyncCount ?? this.pendingSyncCount,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
    );
  }
}

/// Manages active tenant/hospital switching, theme mode, EN/BN locale, and offline queue indicator.
class AppContextNotifier extends Notifier<AppContextState> {
  static const List<TenantOption> _defaultTenants = <TenantOption>[
    TenantOption(
      id: '11111111-1111-4111-8111-111111111111',
      slug: 'helpster-care-bd',
      name: 'Helpster Care Bangladesh',
      aiQuotaMonthly: 10000,
      aiCallsUsed: 248,
      storageQuotaMb: 10240,
      storageUsedMb: 812,
    ),
    TenantOption(
      id: '22222222-2222-4222-8222-222222222222',
      slug: 'helpster-rural-missions',
      name: 'Helpster Rural Missions',
      aiQuotaMonthly: 5000,
      aiCallsUsed: 96,
      storageQuotaMb: 5120,
      storageUsedMb: 310,
    ),
  ];

  static const List<HospitalOption> _defaultHospitals = <HospitalOption>[
    HospitalOption(
      id: 'hosp-dhaka-01',
      tenantId: '11111111-1111-4111-8111-111111111111',
      code: 'DMCH',
      name: 'Dhaka Medical Charity Wing',
      division: 'Dhaka',
      totalBeds: 48,
      occupiedBeds: 36,
      openIcuBeds: 3,
    ),
    HospitalOption(
      id: 'hosp-ctg-02',
      tenantId: '11111111-1111-4111-8111-111111111111',
      code: 'CMCH',
      name: 'Chattogram Maritime Care Hospital',
      division: 'Chattogram',
      totalBeds: 36,
      occupiedBeds: 24,
      openIcuBeds: 4,
    ),
    HospitalOption(
      id: 'hosp-sylhet-03',
      tenantId: '11111111-1111-4111-8111-111111111111',
      code: 'SMCH',
      name: 'Sylhet Tea-Belt Outreach Hospital',
      division: 'Sylhet',
      totalBeds: 28,
      occupiedBeds: 19,
      openIcuBeds: 2,
    ),
    HospitalOption(
      id: 'hosp-rajshahi-04',
      tenantId: '22222222-2222-4222-8222-222222222222',
      code: 'RMCH',
      name: 'Rajshahi North Relief Clinic',
      division: 'Rajshahi',
      totalBeds: 24,
      occupiedBeds: 14,
      openIcuBeds: 2,
    ),
  ];

  static const Set<String> _defaultPermissions = <String>{
    'dashboard.view',
    'patient.create',
    'patient.read',
    'patient.update',
    'patient.approve',
    'patient.reject',
    'patient.assign',
    'patient.export',
    'hospital.view',
    'hospital.create',
    'hospital.update',
    'doctor.assign',
    'document.upload',
    'document_studio.view',
    'document_studio.create',
    'document_studio.manage',
    'prescription.verify',
    'payment.view',
    'payment.record',
    'payment.manage',
    'chat.view',
    'chat.send',
    'ai.use',
    'ai.commit_note',
    'report.export',
    'analytics.view',
    'audit.view',
    'settings.manage',
  };

  @override
  AppContextState build() {
    return const AppContextState(
      tenants: _defaultTenants,
      activeTenantId: '11111111-1111-4111-8111-111111111111',
      hospitals: _defaultHospitals,
      activeHospitalId: 'hosp-dhaka-01',
      activeRoleCode: 'SUPER_ADMIN',
      grantedPermissions: _defaultPermissions,
    );
  }

  void switchTenant(String tenantId) {
    final matchingHospitals = state.hospitals
        .where((h) => h.tenantId == tenantId)
        .toList();
    state = state.copyWith(
      activeTenantId: tenantId,
      activeHospitalId: matchingHospitals.isNotEmpty
          ? matchingHospitals.first.id
          : state.activeHospitalId,
    );
  }

  void switchHospital(String hospitalId) {
    final hosp = state.hospitals.firstWhere(
      (h) => h.id == hospitalId,
      orElse: () => state.activeHospital,
    );
    state = state.copyWith(
      activeHospitalId: hosp.id,
      activeTenantId: hosp.tenantId,
    );
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
  }

  void toggleDarkMode(bool isDark) {
    state = state.copyWith(
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
    );
  }

  void toggleLocale() {
    state = state.copyWith(
      locale: state.isBangla ? const Locale('en') : const Locale('bn'),
    );
  }

  void setOffline(bool offline) {
    state = state.copyWith(isOffline: offline);
  }

  void incrementPendingSync() {
    state = state.copyWith(pendingSyncCount: state.pendingSyncCount + 1);
  }

  void clearPendingSync() {
    state = state.copyWith(pendingSyncCount: 0, isOffline: false);
  }

  void setBiometricEnabled(bool enabled) {
    state = state.copyWith(biometricEnabled: enabled);
  }

  void setActiveRole(String roleCode, {Set<String>? permissions}) {
    state = state.copyWith(
      activeRoleCode: roleCode,
      grantedPermissions: permissions ?? state.grantedPermissions,
    );
  }
}

/// Global Riverpod 3 provider for tenant, hospital, theme, locale & sync state.
final appContextProvider =
    NotifierProvider<AppContextNotifier, AppContextState>(
      AppContextNotifier.new,
    );
