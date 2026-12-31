import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/radius.dart';
import 'package:helpster_care/app/theme/spacing.dart';

/// Accessible, dark/light-adaptive status badge for clinical & workflow states.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.color,
    this.small = false,
  });

  final String label;
  final Color? color;
  final bool small;

  /// Returns an accessible semantic accent color for common status values.
  static Color colorForStatus(String status, {bool isDark = false}) {
    switch (status.toUpperCase()) {
      case 'DRAFT':
      case 'SCHEDULED':
        return isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
      case 'PENDING_DOCUMENTS':
      case 'SUBMITTED':
      case 'UNDER_REVIEW':
      case 'MEDICAL_REVIEW':
      case 'RESERVED':
        return isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
      case 'APPROVED':
      case 'CONFIRMED':
      case 'ACTIVE':
        return isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8);
      case 'ADMITTED':
      case 'IN_TREATMENT':
      case 'IN_PROGRESS':
        return isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0E7C7B);
      case 'COMPLETED':
      case 'DISCHARGED':
      case 'AVAILABLE':
        return isDark ? const Color(0xFF34D399) : const Color(0xFF15803D);
      case 'REJECTED':
      case 'CANCELLED':
      case 'MISSED':
      case 'OCCUPIED':
        return isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
      case 'CLOSED':
        return isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
      case 'FOLLOWUP':
        return isDark ? const Color(0xFFC084FC) : const Color(0xFF7E22CE);
      case 'URGENT':
      case 'HIGH':
        return isDark ? const Color(0xFFFB923C) : const Color(0xFFC2410C);
      default:
        return isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveColor = color ?? colorForStatus(label, isDark: isDark);
    return Semantics(
      label: 'Status: $label',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: small ? AppSpacing.sm : AppSpacing.sm + 2,
          vertical: small ? 3 : AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: effectiveColor.withValues(alpha: isDark ? 0.18 : 0.12),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: effectiveColor.withValues(alpha: 0.38),
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: small ? 11 : 12,
            fontWeight: FontWeight.w700,
            color: effectiveColor,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}
