import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/features/dashboard/providers/dashboard_provider.dart';
import 'package:helpster_care/features/patients/providers/patient_list_provider.dart';
import 'package:helpster_care/shared/models/patient.dart';
import 'package:helpster_care/shared/widgets/widgets.dart';

/// Main dashboard screen visually matched pixel-for-pixel to `OverviewView.java`
/// from the official Helpster Care Android prototype:
///
/// 1. Dark-Forest Hero Card (`Care Coordination Hub`) with live sync pill,
///    RLS scope badge, live search input, division chips, and clinician strip
/// 2. 2×2 Always-Dark Gradient KPI Grid with diagonal `StripedProgressBar`s
/// 3. Featured Patient Spotlight with `HospitalPavilionArtwork` canvas banner
/// 4. Active Case Pipeline with stage filter chips
/// 5. Monthly Care Outcomes (`StripedCapsuleChart`) + v2.0.0 Quick Suite
/// 6. Partner Hospitals Summary & Recent Activity
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedDivision = 'ALL';
  String _selectedStage = 'ALL';
  String? _focusedPatientId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metricsAsync = ref.watch(dashboardControllerProvider);
    final patientsAsync = ref.watch(patientListProvider);
    final appCtx = ref.watch(appContextProvider);
    final semantic = context.helpsterColors;
    final isBn = appCtx.isBangla;

    final metrics = metricsAsync.asData?.value;
    final patients = patientsAsync.asData?.value ?? const <Patient>[];

    if (metrics == null && metricsAsync.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final effectiveMetrics = metrics ?? const DashboardMetrics();

    final filteredPatients = _filterPatients(patients, appCtx);
    final spotlightPatient = _resolveSpotlight(filteredPatients, patients);

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(dashboardControllerProvider.notifier).refresh();
        await ref.read(patientListControllerProvider.notifier).refresh();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Dark-Forest Hero Card
            _buildHeroCard(context, semantic, appCtx, isBn),
            const SizedBox(height: 14),

            // 2. 2×2 Always-Dark Gradient KPI Grid with diagonal striped bars
            _buildKpiGrid(context, effectiveMetrics, appCtx, isBn),
            const SizedBox(height: 14),

            // 3. Featured Patient Spotlight with Sunlit Hospital Pavilion Artwork
            if (spotlightPatient != null) ...[
              _buildSpotlightCard(
                context,
                semantic,
                spotlightPatient,
                appCtx,
                isBn,
              ),
              const SizedBox(height: 14),
            ],

            // 4. Active Case Pipeline
            _buildPipelineCard(
              context,
              semantic,
              filteredPatients,
              spotlightPatient?.id,
              isBn,
            ),
            const SizedBox(height: 14),

            // 5. Monthly Care Outcomes (6-month striped capsule chart)
            _buildOutcomesCard(context, semantic, effectiveMetrics, isBn),
            const SizedBox(height: 14),

            // 6. Helpster Care v2.0.0 Enterprise Quick Suite
            _buildEnterpriseSuiteCard(context, semantic, isBn),
            const SizedBox(height: 14),

            // 7. Partner Hospitals Capacity Summary
            _buildHospitalsSummaryCard(context, semantic, appCtx, isBn),
          ],
        ),
      ),
    );
  }

  List<Patient> _filterPatients(List<Patient> all, AppContextState appCtx) {
    return all.where((p) {
      if (!appCtx.isSuperAdmin &&
          p.hospitalId != null &&
          p.hospitalId != appCtx.activeHospitalId) {
        return false;
      }
      if (_selectedDivision != 'ALL') {
        final hName = (p.hospitalName ?? '').toLowerCase();
        if (!hName.contains(_selectedDivision.toLowerCase())) {
          if (_selectedDivision == 'Chattogram' &&
              !hName.contains('chittagong')) {
            return false;
          } else if (_selectedDivision != 'Chattogram') {
            return false;
          }
        }
      }
      if (_selectedStage != 'ALL') {
        if (p.status.toUpperCase() != _selectedStage) return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final match = p.fullName.toLowerCase().contains(q) ||
            p.patientId.toLowerCase().contains(q) ||
            (p.hospitalName?.toLowerCase().contains(q) ?? false);
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  Patient? _resolveSpotlight(List<Patient> filtered, List<Patient> all) {
    if (_focusedPatientId != null) {
      for (final p in all) {
        if (p.id == _focusedPatientId) return p;
      }
    }
    if (filtered.isNotEmpty) return filtered.first;
    if (all.isNotEmpty) return all.first;
    return null;
  }

  Widget _buildHeroCard(
    BuildContext context,
    HelpsterColors semantic,
    AppContextState appCtx,
    bool isBn,
  ) {
    final offline = appCtx.isOffline;
    final scopeText = appCtx.isSuperAdmin
        ? (isBn ? 'গ্লোবাল · সকল হাসপাতাল' : 'Global · All Hospitals')
        : appCtx.activeHospital.name;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            semantic.heroStart,
            semantic.heroMid,
            semantic.heroEnd,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: semantic.heroBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top meta row: status dot + date + clickable PowerSync Live pill
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: offline
                      ? const Color(0xFFF59E0B)
                      : const Color(0xFF22C55E),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  isBn
                      ? 'বাংলাদেশ · ৩১ ডিসে ২০২৬'
                      : 'Bangladesh · 31 Dec 2026',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFBFE3DF),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              GlowingPressButton(
                borderRadius: 99,
                onTap: () => ref
                    .read(appContextProvider.notifier)
                    .setOffline(!appCtx.isOffline),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: offline
                        ? const Color(0xFF3D2B0D)
                        : const Color(0xFF1D4B45),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: offline
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFF2DD4BF),
                    ),
                  ),
                  child: Text(
                    offline
                        ? (isBn
                            ? 'অফলাইন · ${appCtx.pendingSyncCount}'
                            : 'Offline · ${appCtx.pendingSyncCount}')
                        : (isBn ? 'পাওয়ারসিঙ্ক লাইভ' : 'PowerSync Live'),
                    style: TextStyle(
                      color: offline
                          ? const Color(0xFFFDE68A)
                          : const Color(0xFF86EFAC),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Hero headline
          Text(
            isBn ? 'সেবা সমন্বয় কেন্দ্র' : 'Care Coordination Hub',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${appCtx.activeRoleCode.replaceAll('_', ' ')} · ${appCtx.activeTenant.name}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF9CCBC6),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),

          // Active Tenancy & Hospital Isolation Scope pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0x24FFFFFF),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: appCtx.isSuperAdmin
                    ? const Color(0x445EEAD4)
                    : const Color(0x55FDE68A),
              ),
            ),
            child: Text(
              '${appCtx.isSuperAdmin ? 'SUPER ADMIN · ' : 'RLS ISOLATED · '}$scopeText',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: appCtx.isSuperAdmin
                    ? const Color(0xFF5EEAD4)
                    : const Color(0xFFFDE68A),
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Embedded glassmorphic search bar
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0x1DFFFFFF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0x33FFFFFF)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: Color(0xFF9CCBC6),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(color: Colors.white, fontSize: 13.5),
                    cursorColor: const Color(0xFF5EEAD4),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      hintText: isBn
                          ? 'রোগী, আইডি বা হাসপাতাল অনুসন্ধান করুন...'
                          : 'Search patient, PAT ID, hospital...',
                      hintStyle: const TextStyle(
                        color: Color(0xFF88B9B4),
                        fontSize: 13,
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v.trim()),
                  ),
                ),
                if (_searchQuery.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                    child: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: Color(0xFF9CCBC6),
                    ),
                  ),
              ],
            ),
          ),

          // Division filter pills (Super Admin)
          if (appCtx.isSuperAdmin) ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: const <String>[
                  'ALL',
                  'Dhaka',
                  'Chattogram',
                  'Sylhet',
                  'Rajshahi',
                ].map((div) {
                  final active = _selectedDivision == div;
                  final label = div == 'ALL'
                      ? (isBn ? 'সকল' : 'All')
                      : div;
                  return Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: GlowingPressButton(
                      borderRadius: 99,
                      onTap: () => setState(() => _selectedDivision = div),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? const Color(0xFF5EEAD4)
                              : const Color(0x24FFFFFF),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: active
                                ? const Color(0xFF5EEAD4)
                                : const Color(0x38FFFFFF),
                          ),
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            color: active
                                ? const Color(0xFF05221F)
                                : const Color(0xFFCFE3E0),
                            fontSize: 12,
                            fontWeight:
                                active ? FontWeight.w800 : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],

          const SizedBox(height: 14),

          // Bottom workspace summary + OT Schedule shortcut
          Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 16,
                color: Color(0xFF5EEAD4),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  appCtx.profileFullName.isNotEmpty
                      ? appCtx.profileFullName
                      : (isBn ? 'সুরক্ষিত ক্লিনিক্যাল সেশন' : 'Verified Clinical Session'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFBFE3DF),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              GlowingPressButton(
                borderRadius: 99,
                onTap: () => context.go('/ot-schedule'),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x24FFFFFF),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: const Color(0x38FFFFFF)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 13,
                        color: Color(0xFF5EEAD4),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isBn ? 'ওটি সময়সূচী' : 'OT Schedule',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(
    BuildContext context,
    DashboardMetrics metrics,
    AppContextState appCtx,
    bool isBn,
  ) {
    final occPct = (metrics.occupancyRate * 100).clamp(0, 100);
    final cons = metrics.treatmentsByType['CONSERVATIVE'] ?? 0;
    final surg = metrics.treatmentsByType['SURGICAL'] ?? 0;
    final patientProgress = metrics.totalPatients == 0
        ? 0.0
        : (metrics.activeTreatments / metrics.totalPatients).clamp(0.05, 1.0);
    final treatmentProgress = metrics.activeTreatments == 0
        ? 0.0
        : (metrics.activeTreatments / (metrics.totalPatients > 0 ? metrics.totalPatients : 1))
            .clamp(0.05, 1.0);
    final occupancyProgress =
        metrics.totalBeds == 0 ? 0.0 : (occPct / 100).clamp(0.05, 1.0);
    final approvalProgress = metrics.pendingApprovals == 0
        ? 0.0
        : (metrics.pendingApprovals / 12.0).clamp(0.05, 1.0);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _DarkGradientKpiCard(
                label: isBn ? 'মোট রোগী' : 'Total Patients',
                bigValue: '${metrics.totalPatients}',
                sub: isBn
                    ? '${metrics.activeTreatments}টি সক্রিয় কেস'
                    : '${metrics.activeTreatments} active cases',
                tag: appCtx.isSuperAdmin ? 'ALL' : 'SCOPED',
                progress: patientProgress,
                start: const Color(0xFF072927),
                end: const Color(0xFF0D3F3B),
                border: const Color(0xFF1D625C),
                track: const Color(0xFF164844),
                stripeA: const Color(0xFF14B8A6),
                stripeB: const Color(0xFF0D9488),
                accent: const Color(0xFF5EEAD4),
                onTap: () => context.go('/patients'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DarkGradientKpiCard(
                label: isBn ? 'চলমান চিকিৎসা' : 'Active Treatments',
                bigValue: '${metrics.activeTreatments}',
                sub: isBn
                    ? '$cons কনজ · $surg সার্জ'
                    : '$cons cons · $surg surg',
                tag: 'LIVE',
                progress: treatmentProgress,
                start: const Color(0xFF072D1F),
                end: const Color(0xFF0F4B32),
                border: const Color(0xFF1C6B47),
                track: const Color(0xFF175339),
                stripeA: const Color(0xFF22C55E),
                stripeB: const Color(0xFF16A34A),
                accent: const Color(0xFF86EFAC),
                onTap: () => context.go('/treatments'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _DarkGradientKpiCard(
                label: isBn ? 'বেড ব্যবহার' : 'Bed Occupancy',
                bigValue: '${occPct.toStringAsFixed(1)}%',
                sub:
                    '${metrics.occupiedBeds}/${metrics.totalBeds} · ${metrics.availableBeds} free',
                tag: '${metrics.hospitalCount} HOSP',
                progress: occupancyProgress,
                start: const Color(0xFF0E1F36),
                end: const Color(0xFF173459),
                border: const Color(0xFF2A5084),
                track: const Color(0xFF1F3F69),
                stripeA: const Color(0xFF60A5FA),
                stripeB: const Color(0xFF3B82F6),
                accent: const Color(0xFF93C5FD),
                onTap: () => context.go('/hospitals'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DarkGradientKpiCard(
                label: isBn ? 'অপেক্ষমান অনুমোদন' : 'Pending Approvals',
                bigValue: '${metrics.pendingApprovals}',
                sub: isBn ? 'জরুরি পর্যালোচনা' : 'Urgent RBAC review',
                tag: isBn ? 'অনুমতি' : 'RBAC',
                progress: approvalProgress,
                start: const Color(0xFF2D1B08),
                end: const Color(0xFF4A2D0D),
                border: const Color(0xFF734918),
                track: const Color(0xFF543513),
                stripeA: const Color(0xFFF59E0B),
                stripeB: const Color(0xFFD97706),
                accent: const Color(0xFFFCD34D),
                onTap: () => context.go('/approvals'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSpotlightCard(
    BuildContext context,
    HelpsterColors semantic,
    Patient pt,
    AppContextState appCtx,
    bool isBn,
  ) {
    final age = pt.dateOfBirth != null
        ? (DateTime.now().difference(pt.dateOfBirth!).inDays ~/ 365)
        : 34;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: semantic.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: semantic.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PrototypeSectionHeader(
            title: isBn ? 'নির্বাচিত রোগী হাইলাইট' : 'Featured Patient Spotlight',
            subtitle: isBn
                ? 'যে কোনো কেসে ট্যাপ করে দেখুন'
                : 'Tap any pipeline case to focus',
            actionLabel: isBn ? 'সব দেখুন' : 'View All',
            onAction: () => context.go('/patients'),
          ),
          const SizedBox(height: 10),

          // Sunlit Vector Hospital Pavilion Artwork Banner with overlaid badges
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 152,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const HospitalPavilionArtwork(height: 152, borderRadius: 16),
                  Positioned(
                    top: 10,
                    left: 10,
                    right: 10,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xD9062825),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: const Color(0x66F87171),
                            ),
                          ),
                          child: const Text(
                            'URGENT',
                            style: TextStyle(
                              color: Color(0xFFFCA5A5),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xD9062825),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: const Color(0x555EEAD4),
                            ),
                          ),
                          child: Text(
                            pt.patientId,
                            style: const TextStyle(
                              color: Color(0xFF5EEAD4),
                              fontSize: 10,
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 10,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pt.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${age}y · ${pt.gender ?? 'N/A'} · ${pt.hospitalName ?? appCtx.activeHospital.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFDCEEEA),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // 3-tile clinical strip
          Row(
            children: [
              Expanded(
                child: _ClinicalTile(
                  label: isBn ? 'রক্তের গ্রুপ' : 'Blood',
                  value: pt.bloodGroup ?? 'B+',
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: _ClinicalTile(
                  label: isBn ? 'অবস্থা' : 'Stage',
                  value: pt.status.replaceAll('_', ' '),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: _ClinicalTile(
                  label: isBn ? 'অগ্রগতি' : 'Progress',
                  value: '72%',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Assigned clinician strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: semantic.subcard,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: semantic.borderSubtle),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: semantic.heroMid,
                    shape: BoxShape.circle,
                  ),
                  child: const Text(
                    'TP',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appCtx.profileFullName.isNotEmpty
                            ? appCtx.profileFullName
                            : (isBn ? 'দায়িত্বপ্রাপ্ত চিকিৎসক' : 'Assigned Clinician'),
                        style: TextStyle(
                          color: semantic.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        isBn
                            ? 'প্রি-অপারেটিভ কার্ডিয়াক মূল্যায়ন ও ফান্ডিং পর্যালোচনা সম্পন্ন'
                            : 'Pre-operative evaluation & charity grant verification active.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: semantic.muted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 11),

          // Action buttons with press-only glowing rim
          Row(
            children: [
              Expanded(
                child: GlowingPressButton(
                  borderRadius: 14,
                  onTap: () => context.push('/patients/${pt.id}'),
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: semantic.subcard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: semantic.borderStrong),
                    ),
                    child: Text(
                      isBn ? 'বিস্তারিত' : 'Details',
                      style: TextStyle(
                        color: semantic.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GlowingPressButton(
                  borderRadius: 14,
                  onTap: () => context.go('/approvals'),
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: semantic.heroMid,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: semantic.heroBorder),
                    ),
                    child: Text(
                      isBn ? 'অনুমোদন ডেস্ক' : 'Approvals Desk',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPipelineCard(
    BuildContext context,
    HelpsterColors semantic,
    List<Patient> items,
    String? focusedId,
    bool isBn,
  ) {
    const stages = <(String, String, String)>[
      ('ALL', 'All', 'সকল'),
      ('ADMITTED', 'Admitted', 'ভর্তি'),
      ('IN_TREATMENT', 'Treatment', 'চিকিৎসাধীন'),
      ('APPROVED', 'Approved', 'অনুমোদিত'),
      ('FOLLOWUP', 'Follow-up', 'ফলো-আপ'),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: semantic.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: semantic.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PrototypeSectionHeader(
            title: isBn ? 'সক্রিয় কেস পাইপলাইন' : 'Active Case Pipeline',
            subtitle: isBn
                ? 'অফলাইন-ফার্স্ট ক্লিনিক্যাল কর্মপ্রবাহ'
                : 'Offline-first clinical workflow',
            actionLabel: isBn ? 'রেজিস্ট্রি' : 'Registry',
            onAction: () => context.go('/patients'),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: stages.map((st) {
                final active = _selectedStage == st.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GlowingPressButton(
                    borderRadius: 99,
                    onTap: () => setState(() => _selectedStage = st.$1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: active ? semantic.heroMid : semantic.subcard,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: active
                              ? semantic.heroMid
                              : semantic.borderSubtle,
                        ),
                      ),
                      child: Text(
                        isBn ? st.$3 : st.$2,
                        style: TextStyle(
                          color: active ? Colors.white : semantic.muted,
                          fontSize: 12,
                          fontWeight:
                              active ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
              decoration: BoxDecoration(
                color: semantic.subcard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: semantic.borderSubtle),
              ),
              child: Text(
                isBn
                    ? 'বর্তমান ফিল্টারে কোনো রোগী পাওয়া যায়নি।'
                    : 'No matching cases for the current filter.',
                textAlign: TextAlign.center,
                style: TextStyle(color: semantic.muted, fontSize: 12.5),
              ),
            )
          else
            ...items.take(4).map((pt) {
              final focused = pt.id == focusedId;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GlowingPressButton(
                  borderRadius: 14,
                  onTap: () {
                    if (focused) {
                      context.push('/patients/${pt.id}');
                    } else {
                      setState(() => _focusedPatientId = pt.id);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: focused
                          ? semantic.brandTealSoft
                          : semantic.subcard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: focused
                            ? semantic.brandTeal
                            : semantic.borderSubtle,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pt.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: semantic.ink,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${pt.patientId} · ${pt.hospitalName ?? 'Assigned Facility'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: semantic.muted,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: semantic.brandTealSoft,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: semantic.brandTealBorder),
                          ),
                          child: Text(
                            pt.status.replaceAll('_', ' '),
                            style: TextStyle(
                              color: Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? semantic.brandTealBright
                                  : semantic.brandTeal,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildOutcomesCard(
    BuildContext context,
    HelpsterColors semantic,
    DashboardMetrics metrics,
    bool isBn,
  ) {
    final chartData = metrics.surgeriesByDay
        .asMap()
        .entries
        .map(
          (e) => StripedBarDatum(
            label: e.value.day.length >= 10
                ? e.value.day.substring(5)
                : e.value.day,
            value: e.value.count.toDouble(),
            highlighted: e.key == metrics.surgeriesByDay.length - 1,
          ),
        )
        .toList();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: semantic.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: semantic.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PrototypeSectionHeader(
            title: isBn ? 'চিকিৎসা ফলাফল' : 'Clinical Care Outcomes',
            subtitle: isBn
                ? 'গত ৭ দিনের সফল কেস ও ওটি অগ্রগতি'
                : '7-day clinical throughput & recovery trend',
            actionLabel: isBn ? 'বিশ্লেষণ' : 'Analytics',
            onAction: () => context.go('/analytics'),
          ),
          const SizedBox(height: 12),
          if (chartData.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
              decoration: BoxDecoration(
                color: semantic.subcard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: semantic.borderSubtle),
              ),
              child: Text(
                isBn
                    ? 'এখনো কোনো চিকিৎসার ফলাফল নথিভুক্ত হয়নি।'
                    : 'No clinical outcomes recorded yet. Trend bars appear automatically as treatments are logged.',
                textAlign: TextAlign.center,
                style: TextStyle(color: semantic.muted, fontSize: 12.5),
              ),
            )
          else
            StripedCapsuleChart(data: chartData),
        ],
      ),
    );
  }

  Widget _buildEnterpriseSuiteCard(
    BuildContext context,
    HelpsterColors semantic,
    bool isBn,
  ) {
    final shortcuts = <(String, IconData, String)>[
      (
        isBn ? 'ডকুমেন্ট স্টুডিও' : 'Document Studio',
        Icons.description_rounded,
        '/document-studio',
      ),
      (
        isBn ? 'bKash / Nagad' : 'BD Payments',
        Icons.payments_rounded,
        '/payments',
      ),
      (
        isBn ? 'ডাক্তার তালিকা' : 'Doctors',
        Icons.badge_rounded,
        '/doctors',
      ),
      (
        isBn ? 'মেডিকেল ভল্ট' : 'Doc Vault',
        Icons.folder_special_rounded,
        '/documents',
      ),
      (
        isBn ? 'রিপোর্ট ও এক্সপোর্ট' : 'Reports',
        Icons.assessment_rounded,
        '/reports',
      ),
      (
        isBn ? 'অডিট লগ' : 'Audit Log',
        Icons.policy_rounded,
        '/audit',
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: semantic.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: semantic.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PrototypeSectionHeader(
            title: isBn ? 'হেল্পস্টার v2.0 মডিউল' : 'Helpster Care Suite',
            subtitle: isBn
                ? 'ডকুমেন্ট, পেমেন্ট, রিপোর্ট ও অডিট শর্টকাট'
                : 'Invoices, QR PDFs, bKash/Nagad & Compliance',
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: shortcuts.map((item) {
              return GlowingPressButton(
                borderRadius: 12,
                onTap: () => context.go(item.$3),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: semantic.subcard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: semantic.borderSubtle),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(item.$2, size: 16, color: semantic.aiAccent),
                      const SizedBox(width: 6),
                      Text(
                        item.$1,
                        style: TextStyle(
                          color: semantic.ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildHospitalsSummaryCard(
    BuildContext context,
    HelpsterColors semantic,
    AppContextState appCtx,
    bool isBn,
  ) {
    final hospitals = appCtx.scopedHospitals;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: semantic.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: semantic.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PrototypeSectionHeader(
            title: isBn ? 'পার্টনার হাসপাতাল' : 'Partner Hospitals',
            subtitle: isBn
                ? 'বেড ও আইসিইউ ধারণক্ষমতা'
                : 'Live ward & ICU bed readiness',
            actionLabel: isBn ? 'বেড ম্যাপ' : 'Bed Map',
            onAction: () => context.go('/hospitals'),
          ),
          const SizedBox(height: 10),
          if (hospitals.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
              decoration: BoxDecoration(
                color: semantic.subcard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: semantic.borderSubtle),
              ),
              child: Text(
                isBn
                    ? 'এখনো কোনো পার্টনার হাসপাতাল যোগ করা হয়নি। হাসপাতাল ট্যাব থেকে যোগ করুন।'
                    : 'No partner hospitals added yet. Register your first facility from the Hospitals tab.',
                textAlign: TextAlign.center,
                style: TextStyle(color: semantic.muted, fontSize: 12.5),
              ),
            )
          else
            ...hospitals.map((h) {
              final pct = h.totalBeds > 0 ? h.occupiedBeds / h.totalBeds : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlowingPressButton(
                  borderRadius: 14,
                  onTap: () => context.go('/hospitals'),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: semantic.subcard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: semantic.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                h.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: semantic.ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              '${h.occupiedBeds}/${h.totalBeds}',
                              style: TextStyle(
                                color: semantic.muted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        StripedProgressBar(
                          progress: pct,
                          height: 8,
                          trackColor: semantic.stripeTrack,
                          stripeColorA: const Color(0xFF14B8A6),
                          stripeColorB: const Color(0xFF0E7C7B),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _DarkGradientKpiCard extends StatelessWidget {
  const _DarkGradientKpiCard({
    required this.label,
    required this.bigValue,
    required this.sub,
    required this.tag,
    required this.progress,
    required this.start,
    required this.end,
    required this.border,
    required this.track,
    required this.stripeA,
    required this.stripeB,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final String bigValue;
  final String sub;
  final String tag;
  final double progress;
  final Color start;
  final Color end;
  final Color border;
  final Color track;
  final Color stripeA;
  final Color stripeB;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlowingPressButton(
      borderRadius: 18,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[start, end],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFCFE1DF),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: accent.withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    tag,
                    style: TextStyle(
                      color: accent,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              bigValue,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.w800,
                fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF9EB8B5),
                fontSize: 10.5,
              ),
            ),
            const SizedBox(height: 10),
            StripedProgressBar(
              progress: progress,
              trackColor: track,
              stripeColorA: stripeA,
              stripeColorB: stripeB,
            ),
          ],
        ),
      ),
    );
  }
}

class _ClinicalTile extends StatelessWidget {
  const _ClinicalTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final semantic = context.helpsterColors;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: semantic.subcard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: semantic.borderSubtle),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: semantic.subtle,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: semantic.ink,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _PrototypeSectionHeader extends StatelessWidget {
  const _PrototypeSectionHeader({
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final semantic = context.helpsterColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: semantic.ink,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: semantic.muted,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(width: 8),
          GlowingPressButton(
            borderRadius: 99,
            onTap: onAction,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: semantic.brandTealSoft,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: semantic.brandTealBorder),
              ),
              child: Text(
                actionLabel!,
                style: TextStyle(
                  color: isDark ? semantic.brandTealBright : semantic.brandTeal,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
