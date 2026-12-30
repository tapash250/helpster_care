import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/radius.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';
import 'package:helpster_care/shared/models/bed.dart';
import 'package:helpster_care/shared/widgets/empty_state.dart';

/// Displays an interactive hospital bed grid using semantic [HelpsterColors]
/// tokens (zero hardcoded colors) with ICU & Reserved bed lock guards.
class BedGrid extends StatelessWidget {
  const BedGrid({
    super.key,
    required this.beds,
    this.onBedTap,
    this.onAdd,
    this.onEdit,
    this.isLoading = false,
  });

  final List<Bed> beds;
  final void Function(Bed)? onBedTap;
  final VoidCallback? onAdd;
  final void Function(Bed)? onEdit;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (beds.isEmpty) {
      return EmptyState(
        title: 'No Beds',
        subtitle: 'Add a bed to this ward.',
        icon: Icons.hotel_outlined,
        actionLabel: 'Add Bed',
        onAction: onAdd,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (onAdd != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              0,
            ),
            child: Row(
              children: [
                Text(
                  '${beds.length} bed${beds.length == 1 ? '' : 's'}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                FilledButton.tonalIcon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              childAspectRatio: 1.0,
              crossAxisSpacing: AppSpacing.sm,
              mainAxisSpacing: AppSpacing.sm,
            ),
            itemCount: beds.length,
            itemBuilder: (context, index) {
              final bed = beds[index];
              return _BedTile(
                bed: bed,
                onTap: onBedTap != null ? () => onBedTap!(bed) : null,
                onEdit: onEdit != null ? () => onEdit!(bed) : null,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BedTile extends StatelessWidget {
  const _BedTile({required this.bed, this.onTap, this.onEdit});

  final Bed bed;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;

  Color _statusColor(BuildContext context, String status) {
    final semantic = context.helpsterColors;
    switch (status.toUpperCase()) {
      case 'AVAILABLE':
        return semantic.success;
      case 'OCCUPIED':
        return semantic.danger;
      case 'RESERVED':
        return semantic.warning;
      case 'CLEANING':
        return semantic.info;
      default:
        return Theme.of(context).colorScheme.outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;
    final isIcu = bed.bedNumber.toUpperCase().contains('ICU');
    final isProtected = isIcu || bed.status.toUpperCase() == 'RESERVED';
    final statusColor = _statusColor(context, bed.status);

    return Semantics(
      button: true,
      label:
          'Bed ${bed.bedNumber}, status ${bed.status}${isProtected ? ', lock protected' : ''}',
      child: InkWell(
        onTap: onTap,
        onLongPress: onEdit,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Container(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(
              color: (isIcu ? semantic.icuLock : statusColor).withValues(
                alpha: 0.55,
              ),
              width: 1.5,
            ),
          ),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      bed.status.toUpperCase() == 'OCCUPIED'
                          ? Icons.person
                          : Icons.hotel_outlined,
                      size: 18,
                      color: statusColor,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      bed.bedNumber,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (isProtected)
                Positioned(
                  top: 4,
                  right: 4,
                  child: Icon(
                    Icons.lock_outline,
                    size: 12,
                    color: isIcu ? semantic.icuLock : semantic.warning,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
