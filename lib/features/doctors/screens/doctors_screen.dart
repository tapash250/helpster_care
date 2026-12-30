import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/features/doctors/repositories/doctor_repository.dart';
import 'package:helpster_care/shared/widgets/empty_state.dart';

/// Hospital-scoped Doctors Directory screen.
class DoctorsScreen extends ConsumerStatefulWidget {
  const DoctorsScreen({super.key});

  @override
  ConsumerState<DoctorsScreen> createState() => _DoctorsScreenState();
}

class _DoctorsScreenState extends ConsumerState<DoctorsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final doctors = ref.watch(scopedDoctorsProvider(_query));
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Search doctors by name, specialty, or BMDC Reg No...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (val) => setState(() => _query = val),
          ),
        ),
        Expanded(
          child: doctors.isEmpty
              ? const EmptyState(
                  title: 'No Clinicians Found',
                  subtitle:
                      'No doctors match this filter in your hospital scope.',
                  icon: Icons.badge_outlined,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    AppSpacing.xl,
                  ),
                  itemCount: doctors.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, idx) {
                    final doc = doctors[idx];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Icon(
                            Icons.medical_information_rounded,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        title: Text(
                          doc.fullName,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${doc.specialty} • ${doc.qualification}\n${doc.bmdcRegNo} • ${doc.department}',
                        ),
                        isThreeLine: true,
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              doc.isOnDuty ? 'On Duty' : 'Off Duty',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: doc.isOnDuty
                                    ? semantic.success
                                    : theme.colorScheme.outline,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${doc.activePatients} cases',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
