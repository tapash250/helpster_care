/// Domain-specific exception hierarchy for Helpster Care.
///
/// Generic `Exception` is discouraged (AGENTS.md §164). Throw the most specific
/// type so callers can handle, log, recover, and notify intentionally (§162).
library;

/// Base type for all Helpster Care domain exceptions.
sealed class AppException implements Exception {
  /// Creates an [AppException] with a human-readable [message] and optional
  /// machine-readable [code].
  const AppException(this.message, {this.code});

  /// Human-readable description (must never contain PHI — §80, §163).
  final String message;

  /// Optional stable error code (see API Error Catalogue, Appendix J).
  final String? code;

  @override
  String toString() => '$runtimeType(${code ?? '-'}): $message';
}

/// Thrown when a requested patient cannot be found.
class PatientNotFoundException extends AppException {
  /// Creates a [PatientNotFoundException].
  const PatientNotFoundException([super.message = 'Patient not found'])
      : super(code: 'PATIENT_NOT_FOUND');
}

/// Thrown when a user is not assigned to the required hospital.
class HospitalNotAssignedException extends AppException {
  /// Creates a [HospitalNotAssignedException].
  const HospitalNotAssignedException([super.message = 'Hospital not assigned'])
      : super(code: 'HOSPITAL_NOT_ASSIGNED');
}

/// Thrown when the caller lacks a required permission.
class PermissionDeniedException extends AppException {
  /// Creates a [PermissionDeniedException].
  const PermissionDeniedException([super.message = 'Permission denied'])
      : super(code: 'PERMISSION_DENIED');
}

/// Thrown when offline synchronization fails or conflicts.
class SynchronizationException extends AppException {
  /// Creates a [SynchronizationException].
  const SynchronizationException([super.message = 'Synchronization failed'])
      : super(code: 'SYNC_CONFLICT');
}

/// Thrown when input validation fails.
class ValidationException extends AppException {
  /// Creates a [ValidationException].
  const ValidationException([super.message = 'Validation failed'])
      : super(code: 'VALIDATION_FAILED');
}

/// Thrown when a document upload fails.
class DocumentUploadException extends AppException {
  /// Creates a [DocumentUploadException].
  const DocumentUploadException([super.message = 'Document upload failed'])
      : super(code: 'DOCUMENT_UPLOAD_FAILED');
}
