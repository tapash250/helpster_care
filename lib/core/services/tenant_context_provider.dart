/// Active tenant, hospital switcher, theme mode, locale (EN/BN), RBAC role
/// permissions, local profile cache, and offline sync state for Helpster Care v2.0.0.
///
/// Starts completely clean (zero mock tenants, hospitals, or staff names) and
/// hydrates strictly from the authenticated user's session and backend records.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_preferences_service.dart';
import 'auth_service.dart';

/// Represents an organization/charity tenant accessible to the signed-in user.
@immutable
class TenantOption {
  const TenantOption({
    required this.id,
    required this.slug,
    required this.name,
    this.aiQuotaMonthly = 10000,
    this.aiCallsUsed = 0,
    this.storageQuotaMb = 10240,
    this.storageUsedMb = 0,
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
    this.profileFullName = '',
    this.profileEmail = '',
    this.profilePhone = '',
    this.localAvatarPath,
    this.textScaleFactor,
    this.reducedMotion = false,
    this.onboardingCompleted = false,
    this.recentSearches = const <String>[],
  });

  static const TenantOption emptyTenant = TenantOption(
    id: '',
    slug: '',
    name: 'Helpster Care Workspace',
    aiQuotaMonthly: 10000,
    aiCallsUsed: 0,
    storageQuotaMb: 10240,
    storageUsedMb: 0,
  );

  static const HospitalOption emptyHospital = HospitalOption(
    id: '',
    tenantId: '',
    code: 'NONE',
    name: 'No Facility Assigned',
    division: '',
    totalBeds: 0,
    occupiedBeds: 0,
    openIcuBeds: 0,
  );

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
  final String profileFullName;
  final String profileEmail;
  final String profilePhone;
  final String? localAvatarPath;
  final double? textScaleFactor;
  final bool reducedMotion;
  final bool onboardingCompleted;
  final List<String> recentSearches;

  bool get isSuperAdmin => activeRoleCode == 'SUPER_ADMIN';
  bool get isBangla => locale.languageCode == 'bn';
  bool get hasTenants => tenants.isNotEmpty;
  bool get hasHospitals => hospitals.isNotEmpty;

  TenantOption get activeTenant {
    if (tenants.isEmpty) return emptyTenant;
    return tenants.firstWhere(
      (t) => t.id == activeTenantId,
      orElse: () => tenants.first,
    );
  }

  HospitalOption get activeHospital {
    if (hospitals.isEmpty) return emptyHospital;
    return hospitals.firstWhere(
      (h) => h.id == activeHospitalId,
      orElse: () => hospitals.first,
    );
  }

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
    String? profileFullName,
    String? profileEmail,
    String? profilePhone,
    String? localAvatarPath,
    bool clearLocalAvatar = false,
    double? textScaleFactor,
    bool resetTextScaleFactor = false,
    bool? reducedMotion,
    bool? onboardingCompleted,
    List<String>? recentSearches,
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
      profileFullName: profileFullName ?? this.profileFullName,
      profileEmail: profileEmail ?? this.profileEmail,
      profilePhone: profilePhone ?? this.profilePhone,
      localAvatarPath: clearLocalAvatar
          ? null
          : (localAvatarPath ?? this.localAvatarPath),
      textScaleFactor: resetTextScaleFactor
          ? null
          : (textScaleFactor ?? this.textScaleFactor),
      reducedMotion: reducedMotion ?? this.reducedMotion,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      recentSearches: recentSearches ?? this.recentSearches,
    );
  }
}

/// Manages active tenant/hospital switching, RBAC permissions, theme mode,
/// EN/BN locale, local profile state, and offline sync queue counters.
class AppContextNotifier extends Notifier<AppContextState> {
  static const Set<String> _allPermissions = <String>{
    'dashboard.view',
    'patient.create',
    'patient.read',
    'patient.update',
    'patient.delete',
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

  /// Canonical permission matrix for all 7 Helpster Care RBAC roles (AGENTS.md §5).
  static Set<String> permissionsForRole(String roleCode) {
    switch (roleCode.toUpperCase()) {
      case 'SUPER_ADMIN':
        return _allPermissions;
      case 'ADMIN':
        return const <String>{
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
          'payment.view',
          'payment.record',
          'payment.manage',
          'chat.view',
          'chat.send',
          'ai.use',
          'report.export',
          'analytics.view',
          'audit.view',
          'settings.manage',
        };
      case 'CASE_MANAGER':
        return const <String>{
          'dashboard.view',
          'patient.create',
          'patient.read',
          'patient.update',
          'patient.assign',
          'hospital.view',
          'document.upload',
          'document_studio.view',
          'document_studio.create',
          'payment.view',
          'payment.record',
          'chat.view',
          'chat.send',
          'ai.use',
          'report.export',
          'analytics.view',
        };
      case 'FIELD_OFFICER':
        return const <String>{
          'dashboard.view',
          'patient.create',
          'patient.read',
          'patient.update',
          'hospital.view',
          'document.upload',
          'chat.view',
          'chat.send',
          'ai.use',
        };
      case 'DOCTOR':
        return const <String>{
          'dashboard.view',
          'patient.read',
          'patient.update',
          'hospital.view',
          'document.upload',
          'document_studio.view',
          'document_studio.create',
          'prescription.verify',
          'chat.view',
          'chat.send',
          'ai.use',
          'ai.commit_note',
        };
      case 'VOLUNTEER':
        return const <String>{
          'dashboard.view',
          'patient.create',
          'patient.read',
          'hospital.view',
          'document.upload',
          'chat.view',
          'chat.send',
        };
      case 'AUDITOR':
        return const <String>{
          'dashboard.view',
          'patient.read',
          'hospital.view',
          'payment.view',
          'report.export',
          'analytics.view',
          'audit.view',
        };
      default:
        return const <String>{};
    }
  }

  @override
  AppContextState build() {
    return const AppContextState(
      tenants: <TenantOption>[],
      activeTenantId: '',
      hospitals: <HospitalOption>[],
      activeHospitalId: '',
      activeRoleCode: '',
      grantedPermissions: <String>{},
    );
  }

  /// Hydrates workspace identity from a live authenticated Supabase [User].
  void syncFromAuthenticatedUser(
    User user, {
    String? roleCode,
    List<TenantOption>? tenants,
    List<HospitalOption>? hospitals,
  }) {
    final effectiveRole = (roleCode != null && roleCode.trim().isNotEmpty)
        ? roleCode.toUpperCase()
        : (state.activeRoleCode.isNotEmpty ? state.activeRoleCode : 'ADMIN');
    final nextTenants = tenants ?? state.tenants;
    final nextHospitals = hospitals ?? state.hospitals;

    state = state.copyWith(
      profileFullName: user.fullName,
      profileEmail: user.email ?? '',
      profilePhone: user.profilePhone ?? '',
      activeRoleCode: effectiveRole,
      grantedPermissions: permissionsForRole(effectiveRole),
      tenants: nextTenants,
      activeTenantId: nextTenants.isNotEmpty
          ? (nextTenants.any((t) => t.id == state.activeTenantId)
                ? state.activeTenantId
                : nextTenants.first.id)
          : '',
      hospitals: nextHospitals,
      activeHospitalId: nextHospitals.isNotEmpty
          ? (nextHospitals.any((h) => h.id == state.activeHospitalId)
                ? state.activeHospitalId
                : nextHospitals.first.id)
          : '',
    );
  }

  void setTenants(List<TenantOption> tenants) {
    state = state.copyWith(
      tenants: tenants,
      activeTenantId: tenants.isNotEmpty
          ? (tenants.any((t) => t.id == state.activeTenantId)
                ? state.activeTenantId
                : tenants.first.id)
          : '',
    );
  }

  void setHospitals(List<HospitalOption> hospitals) {
    state = state.copyWith(
      hospitals: hospitals,
      activeHospitalId: hospitals.isNotEmpty
          ? (hospitals.any((h) => h.id == state.activeHospitalId)
                ? state.activeHospitalId
                : hospitals.first.id)
          : '',
    );
  }

  void switchTenant(String tenantId) {
    if (!state.isSuperAdmin && tenantId != state.activeTenantId) return;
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
    if (!state.isSuperAdmin && hospitalId != state.activeHospitalId) return;
    if (state.hospitals.isEmpty) return;
    final hosp = state.hospitals.firstWhere(
      (h) => h.id == hospitalId,
      orElse: () => state.activeHospital,
    );
    state = state.copyWith(
      activeHospitalId: hosp.id,
      activeTenantId: hosp.tenantId,
    );
  }

  final AppPreferencesService _prefs = AppPreferencesService();
  bool _prefsHydrated = false;

  /// Loads persisted theme, language, accessibility, onboarding, and recent
  /// search preferences from secure local storage.
  Future<void> hydratePreferences() async {
    if (_prefsHydrated) return;
    _prefsHydrated = true;
    final loaded = await _prefs.load();
    state = state.copyWith(
      themeMode: loaded.themeMode,
      locale: Locale(loaded.languageCode),
      textScaleFactor: loaded.textScaleFactor,
      resetTextScaleFactor: loaded.textScaleFactor == null,
      reducedMotion: loaded.reducedMotion,
      onboardingCompleted: loaded.onboardingCompleted,
      recentSearches: loaded.recentSearches,
    );
  }

  void _persistPreferences() {
    unawaited(
      _prefs.save(
        PersistedAppPreferences(
          themeMode: state.themeMode,
          languageCode: state.locale.languageCode,
          textScaleFactor: state.textScaleFactor,
          reducedMotion: state.reducedMotion,
          onboardingCompleted: state.onboardingCompleted,
          recentSearches: state.recentSearches,
        ),
      ),
    );
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    _persistPreferences();
  }

  void toggleDarkMode(bool isDark) {
    state = state.copyWith(
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
    );
    _persistPreferences();
  }

  void toggleLocale() {
    state = state.copyWith(
      locale: state.isBangla ? const Locale('en') : const Locale('bn'),
    );
    _persistPreferences();
  }

  void setLocale(Locale locale) {
    state = state.copyWith(locale: locale);
    _persistPreferences();
  }

  /// Sets an explicit text scale override (`0.85`–`1.40`), or `null` to follow
  /// the Android system font size.
  void setTextScaleFactor(double? factor) {
    if (factor == null) {
      state = state.copyWith(resetTextScaleFactor: true);
    } else {
      state = state.copyWith(textScaleFactor: factor.clamp(0.85, 1.4));
    }
    _persistPreferences();
  }

  void setReducedMotion(bool reduced) {
    state = state.copyWith(reducedMotion: reduced);
    _persistPreferences();
  }

  void markOnboardingCompleted() {
    state = state.copyWith(onboardingCompleted: true);
    _persistPreferences();
  }

  void addRecentSearch(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final next = <String>[
      trimmed,
      ...state.recentSearches.where(
        (q) => q.toLowerCase() != trimmed.toLowerCase(),
      ),
    ].take(8).toList();
    state = state.copyWith(recentSearches: next);
    _persistPreferences();
  }

  void clearRecentSearches() {
    state = state.copyWith(recentSearches: const <String>[]);
    _persistPreferences();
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

  /// Updates the active role and strictly binds its canonical RBAC permission set.
  void setActiveRole(String roleCode, {Set<String>? permissions}) {
    final normalized = roleCode.toUpperCase();
    state = state.copyWith(
      activeRoleCode: normalized,
      grantedPermissions: permissions ?? permissionsForRole(normalized),
    );
  }

  /// Updates cached profile metadata (works in both online & offline modes).
  void updateProfile({
    String? fullName,
    String? email,
    String? phone,
    String? localAvatarPath,
  }) {
    state = state.copyWith(
      profileFullName: fullName,
      profileEmail: email,
      profilePhone: phone,
      localAvatarPath: localAvatarPath,
    );
  }

  /// Clears ALL user-specific state on sign-out or account deletion so no
  /// fallback "Helpster Staff" or stale tenant/hospital data ever remains.
  void resetOnSignOut() {
    state = AppContextState(
      tenants: const <TenantOption>[],
      activeTenantId: '',
      hospitals: const <HospitalOption>[],
      activeHospitalId: '',
      activeRoleCode: '',
      grantedPermissions: const <String>{},
      themeMode: state.themeMode,
      locale: state.locale,
      isOffline: false,
      pendingSyncCount: 0,
      biometricEnabled: false,
      profileFullName: '',
      profileEmail: '',
      profilePhone: '',
      localAvatarPath: null,
      textScaleFactor: state.textScaleFactor,
      reducedMotion: state.reducedMotion,
      onboardingCompleted: state.onboardingCompleted,
      recentSearches: const <String>[],
    );
  }
}

/// Global Riverpod 3 provider for tenant, hospital, theme, locale & sync state.
final appContextProvider =
    NotifierProvider<AppContextNotifier, AppContextState>(
      AppContextNotifier.new,
    );
