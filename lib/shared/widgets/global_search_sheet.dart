import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/radius.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/features/hospitals/providers/hospital_list_provider.dart';
import 'package:helpster_care/features/patients/providers/patient_list_provider.dart';

/// Opens the Modern Android 2026 Global Smart Search modal sheet from any
/// screen (accessible via top app bar Search button or `Ctrl+K` / `Cmd+K`).
Future<void> showGlobalSearchSheet(BuildContext context) {
  HapticFeedback.selectionClick();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const FractionallySizedBox(
      heightFactor: 0.88,
      child: GlobalSearchSheet(),
    ),
  );
}

enum _SearchCategory { all, actions, modules, patients, hospitals }

class _SearchResultItem {
  const _SearchResultItem({
    required this.title,
    required this.subtitle,
    required this.route,
    required this.icon,
    required this.category,
    this.keywords = '',
    this.pushRoute = false,
  });

  final String title;
  final String subtitle;
  final String route;
  final IconData icon;
  final _SearchCategory category;
  final String keywords;
  final bool pushRoute;
}

/// Global Smart Search interface with category filter chips, typo-tolerant
/// subsequence/substring matching, persisted recent queries, and live
/// navigation across all 18 Helpster Care modules, patients, and hospitals.
class GlobalSearchSheet extends ConsumerStatefulWidget {
  const GlobalSearchSheet({super.key});

  @override
  ConsumerState<GlobalSearchSheet> createState() => _GlobalSearchSheetState();
}

class _GlobalSearchSheetState extends ConsumerState<GlobalSearchSheet> {
  final TextEditingController _queryController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String _query = '';
  _SearchCategory _category = _SearchCategory.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _queryController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  static bool _matchesSmart(String haystack, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final h = haystack.toLowerCase();
    if (h.contains(q)) return true;

    // Multi-word AND matching
    final tokens = q.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    if (tokens.length > 1 && tokens.every(h.contains)) return true;

    // Ordered fuzzy subsequence matching for typo/abbreviation tolerance (e.g. "pts" -> "patients")
    var qi = 0;
    for (var hi = 0; hi < h.length && qi < q.length; hi++) {
      if (h.codeUnitAt(hi) == q.codeUnitAt(qi)) {
        qi++;
      }
    }
    if (qi == q.length && q.length >= 3) return true;

    // Single-character typo tolerance (edit distance <= 1) against individual words
    if (q.length >= 4) {
      for (final word in h.split(RegExp(r'[^a-z0-9]+'))) {
        if ((word.length - q.length).abs() <= 1 &&
            _levenshteinWithinOne(word, q)) {
          return true;
        }
      }
    }
    return false;
  }

  static bool _levenshteinWithinOne(String a, String b) {
    if (a == b) return true;
    final la = a.length;
    final lb = b.length;
    if ((la - lb).abs() > 1) return false;
    var i = 0;
    var j = 0;
    var edits = 0;
    while (i < la && j < lb) {
      if (a.codeUnitAt(i) == b.codeUnitAt(j)) {
        i++;
        j++;
      } else {
        edits++;
        if (edits > 1) return false;
        if (la > lb) {
          i++;
        } else if (lb > la) {
          j++;
        } else {
          i++;
          j++;
        }
      }
    }
    if (i < la || j < lb) edits++;
    return edits <= 1;
  }

  List<_SearchResultItem> _buildIndex(
    AppContextState appCtx,
    bool isBn,
  ) {
    final items = <_SearchResultItem>[];

    // Quick Actions
    if (appCtx.hasPermission('patient.create')) {
      items.add(
        _SearchResultItem(
          title: isBn ? 'নতুন রোগী নিবন্ধন' : 'Register New Patient',
          subtitle: isBn ? 'দ্রুত অ্যাকশন · রোগী' : 'Quick Action · Intake',
          route: '/patients/create',
          icon: Icons.person_add_alt_1_rounded,
          category: _SearchCategory.actions,
          keywords: 'new patient intake add register',
          pushRoute: true,
        ),
      );
    }
    if (appCtx.hasPermission('hospital.create')) {
      items.add(
        _SearchResultItem(
          title: isBn ? 'নতুন হাসপাতাল যোগ করুন' : 'Add Partner Hospital',
          subtitle: isBn ? 'দ্রুত অ্যাকশন · হাসপাতাল' : 'Quick Action · Facility',
          route: '/hospitals/new',
          icon: Icons.add_business_rounded,
          category: _SearchCategory.actions,
          keywords: 'new hospital ward bed facility',
          pushRoute: true,
        ),
      );
    }
    items.addAll(<_SearchResultItem>[
      _SearchResultItem(
        title: isBn ? 'সহায়তা ও এফএকিউ' : 'Help, FAQs & Troubleshooting',
        subtitle: isBn ? 'দ্রুত অ্যাকশন · সাপোর্ট' : 'Quick Action · Support',
        route: '/settings/help',
        icon: Icons.help_outline_rounded,
        category: _SearchCategory.actions,
        keywords: 'help faq support contact troubleshoot sync email',
        pushRoute: true,
      ),
      _SearchResultItem(
        title: isBn ? 'প্রোফাইল ও অ্যাকাউন্ট' : 'My Profile & Account',
        subtitle: isBn ? 'দ্রুত অ্যাকশন · প্রোফাইল' : 'Quick Action · Account',
        route: '/settings/profile',
        icon: Icons.manage_accounts_rounded,
        category: _SearchCategory.actions,
        keywords: 'profile account password role security',
        pushRoute: true,
      ),
    ]);

    // 18 Core Modules
    items.addAll(const <_SearchResultItem>[
      _SearchResultItem(
        title: 'Dashboard Overview',
        subtitle: 'KPIs, 7-day occupancy & activity feed',
        route: '/',
        icon: Icons.dashboard_rounded,
        category: _SearchCategory.modules,
        keywords: 'home overview kpi summary',
      ),
      _SearchResultItem(
        title: 'Patients & Intake',
        subtitle: 'Case pipeline, search & registration',
        route: '/patients',
        icon: Icons.people_alt_rounded,
        category: _SearchCategory.modules,
        keywords: 'patients cases intake pipeline',
      ),
      _SearchResultItem(
        title: 'Patient Timeline',
        subtitle: 'Append-only operational care history',
        route: '/patient-timeline',
        icon: Icons.timeline_rounded,
        category: _SearchCategory.modules,
        keywords: 'timeline history activity events',
      ),
      _SearchResultItem(
        title: 'Treatments & OT Schedule',
        subtitle: 'Conservative, surgical & operating theatre',
        route: '/treatments',
        icon: Icons.medical_services_rounded,
        category: _SearchCategory.modules,
        keywords: 'treatments surgery ot theatre followups',
      ),
      _SearchResultItem(
        title: 'Hospitals & Bed Map',
        subtitle: 'Partner facilities, wards & live bed grid',
        route: '/hospitals',
        icon: Icons.local_hospital_rounded,
        category: _SearchCategory.modules,
        keywords: 'hospitals beds icu wards map',
      ),
      _SearchResultItem(
        title: 'Doctors Directory',
        subtitle: 'Clinicians, specialties & assignments',
        route: '/doctors',
        icon: Icons.badge_rounded,
        category: _SearchCategory.modules,
        keywords: 'doctors clinicians specialists staff',
      ),
      _SearchResultItem(
        title: 'Approvals Desk',
        subtitle: 'Charity funding approvals & review queue',
        route: '/approvals',
        icon: Icons.verified_user_rounded,
        category: _SearchCategory.modules,
        keywords: 'approvals charity grants review',
      ),
      _SearchResultItem(
        title: 'Medical Vault',
        subtitle: 'Lab reports, scans, bills & consent files',
        route: '/documents',
        icon: Icons.folder_special_rounded,
        category: _SearchCategory.modules,
        keywords: 'documents vault files xray ct mri',
      ),
      _SearchResultItem(
        title: 'Document Studio & QR Export',
        subtitle: 'Invoices, certificates, prescriptions & QR PDFs',
        route: '/document-studio',
        icon: Icons.description_rounded,
        category: _SearchCategory.modules,
        keywords: 'studio invoice certificate prescription pdf qr zip',
      ),
      _SearchResultItem(
        title: 'Bangladesh Payments',
        subtitle: 'Cash with change, bKash, Nagad & Card',
        route: '/payments',
        icon: Icons.payments_rounded,
        category: _SearchCategory.modules,
        keywords: 'payments bkash nagad cash card billing receipts',
      ),
      _SearchResultItem(
        title: 'Hospital Staff Chat',
        subtitle: 'Hospital-scoped 1:1 DMs & group channels',
        route: '/staff-chat',
        icon: Icons.chat_bubble_rounded,
        category: _SearchCategory.modules,
        keywords: 'chat messages staff group dm',
      ),
      _SearchResultItem(
        title: 'Helpster AI Copilot',
        subtitle: '10 clinician-verified AI decision-support modules',
        route: '/ai-copilot',
        icon: Icons.auto_awesome_rounded,
        category: _SearchCategory.modules,
        keywords: 'ai copilot ocr voice summary forecast diagnosis',
      ),
      _SearchResultItem(
        title: 'Notifications Center',
        subtitle: 'Approval, follow-up & export alerts',
        route: '/notifications',
        icon: Icons.notifications_rounded,
        category: _SearchCategory.modules,
        keywords: 'notifications alerts inbox unread',
      ),
      _SearchResultItem(
        title: 'Reports & Export',
        subtitle: 'Donor, hospital, disease & expense reports',
        route: '/reports',
        icon: Icons.assessment_rounded,
        category: _SearchCategory.modules,
        keywords: 'reports csv pdf donor export',
      ),
      _SearchResultItem(
        title: 'Analytics & Quotas',
        subtitle: 'Occupancy trends, approval velocity & AI usage',
        route: '/analytics',
        icon: Icons.insights_rounded,
        category: _SearchCategory.modules,
        keywords: 'analytics charts trends occupancy quotas',
      ),
      _SearchResultItem(
        title: 'Compliance Audit Log',
        subtitle: 'Immutable compliance trail & actor records',
        route: '/audit',
        icon: Icons.policy_rounded,
        category: _SearchCategory.modules,
        keywords: 'audit compliance security log',
      ),
      _SearchResultItem(
        title: 'Settings, Accessibility & Sync',
        subtitle: 'Theme, language, text size, privacy & account',
        route: '/settings',
        icon: Icons.settings_rounded,
        category: _SearchCategory.modules,
        keywords: 'settings theme dark light system accessibility language privacy',
      ),
    ]);

    // Live Patients (strictly from real synced repository — zero mock records)
    final patientsAsync = ref.watch(patientListControllerProvider);
    final patients = patientsAsync.asData?.value ?? const [];
    for (final patient in patients) {
      items.add(
        _SearchResultItem(
          title: patient.fullName,
          subtitle: '${patient.patientId} · ${patient.status}',
          route: '/patients/${patient.id}',
          icon: Icons.person_outline_rounded,
          category: _SearchCategory.patients,
          keywords:
              '${patient.fullName} ${patient.patientId} ${patient.hospitalName ?? ''} ${patient.bloodGroup ?? ''}',
          pushRoute: true,
        ),
      );
    }

    // Live Partner Hospitals (strictly from real synced repository)
    final hospitalsState = ref.watch(hospitalListControllerProvider);
    for (final hospital in hospitalsState.hospitals) {
      items.add(
        _SearchResultItem(
          title: hospital.name,
          subtitle:
              '${hospital.hospitalType ?? 'Hospital'} · ${hospital.address ?? 'Partner Facility'}',
          route: '/hospitals/${hospital.id}',
          icon: Icons.local_hospital_outlined,
          category: _SearchCategory.hospitals,
          keywords:
              '${hospital.name} ${hospital.hospitalType ?? ''} ${hospital.address ?? ''} ${hospital.registrationNo ?? ''}',
          pushRoute: true,
        ),
      );
    }

    return items;
  }

  void _openItem(_SearchResultItem item) {
    HapticFeedback.selectionClick();
    if (_query.trim().isNotEmpty) {
      ref.read(appContextProvider.notifier).addRecentSearch(_query.trim());
    }
    Navigator.of(context).pop();
    if (item.pushRoute) {
      context.push(item.route);
    } else {
      context.go(item.route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;
    final appCtx = ref.watch(appContextProvider);
    final isBn = appCtx.isBangla;

    final allItems = _buildIndex(appCtx, isBn);
    final filtered = allItems.where((item) {
      if (_category != _SearchCategory.all && item.category != _category) {
        return false;
      }
      return _matchesSmart(
        '${item.title} ${item.subtitle} ${item.keywords}',
        _query,
      );
    }).toList();

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: TextField(
            controller: _queryController,
            focusNode: _focusNode,
            textInputAction: TextInputAction.search,
            onChanged: (value) => setState(() => _query = value),
            onSubmitted: (value) {
              if (value.trim().isNotEmpty) {
                ref.read(appContextProvider.notifier).addRecentSearch(value);
              }
            },
            decoration: InputDecoration(
              hintText: isBn
                  ? 'মডিউল, রোগী, হাসপাতাল বা অ্যাকশন খুঁজুন...'
                  : 'Search modules, patients, hospitals, or actions...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _queryController.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            children: _SearchCategory.values.map((cat) {
              final selected = _category == cat;
              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.xs),
                child: ChoiceChip(
                  label: Text(_categoryLabel(cat, isBn)),
                  selected: selected,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _category = cat);
                  },
                ),
              );
            }).toList(),
          ),
        ),
        if (_query.trim().isEmpty && appCtx.recentSearches.isNotEmpty) ...<Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              0,
            ),
            child: Row(
              children: <Widget>[
                Text(
                  isBn ? 'সাম্প্রতিক অনুসন্ধান' : 'Recent Searches',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => ref
                      .read(appContextProvider.notifier)
                      .clearRecentSearches(),
                  child: Text(isBn ? 'মুছুন' : 'Clear'),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: appCtx.recentSearches.map((recent) {
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: ActionChip(
                    avatar: const Icon(Icons.history_rounded, size: 16),
                    label: Text(recent),
                    onPressed: () {
                      _queryController.text = recent;
                      setState(() => _query = recent);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        const Divider(height: 1),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.search_off_rounded,
                          size: 48,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          isBn
                              ? '"$_query" এর জন্য কোনো ফলাফল পাওয়া যায়নি'
                              : 'No matches for "$_query"',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          isBn
                              ? 'অন্য কোনো শব্দ চেষ্টা করুন বা "সব" ফিল্টারে ফিরে যান।'
                              : 'Try a different keyword or switch back to the All filter.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        FilledButton.tonal(
                          onPressed: () {
                            _queryController.clear();
                            setState(() {
                              _query = '';
                              _category = _SearchCategory.all;
                            });
                          },
                          child: Text(isBn ? 'ফিল্টার রিসেট করুন' : 'Reset Search'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        side: BorderSide(color: semantic.borderSubtle),
                      ),
                      tileColor: semantic.subcard.withValues(alpha: 0.45),
                      leading: CircleAvatar(
                        backgroundColor: semantic.brandTealSoft,
                        child: Icon(
                          item.icon,
                          size: 20,
                          color: semantic.brandTeal,
                        ),
                      ),
                      title: Text(
                        item.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        item.subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _openItem(item),
                    );
                  },
                ),
        ),
      ],
    );
  }

  String _categoryLabel(_SearchCategory cat, bool isBn) {
    switch (cat) {
      case _SearchCategory.all:
        return isBn ? 'সব' : 'All';
      case _SearchCategory.actions:
        return isBn ? 'দ্রুত অ্যাকশন' : 'Quick Actions';
      case _SearchCategory.modules:
        return isBn ? 'মডিউল' : 'Modules';
      case _SearchCategory.patients:
        return isBn ? 'রোগী' : 'Patients';
      case _SearchCategory.hospitals:
        return isBn ? 'হাসপাতাল' : 'Hospitals';
    }
  }
}
