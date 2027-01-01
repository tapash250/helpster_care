/// Reusable styled text field for auth forms.
///
/// Wraps [TextFormField] with Material 3 theming and consistent error handling.
library;

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/radius.dart';
import '../../../app/theme/spacing.dart';

/// A reusable [TextFormField] for authentication screens with consistent
/// Material 3 styling, leading icon, label, and validation error display.
class AuthTextField extends StatelessWidget {
  /// Creates an [AuthTextField].
  const AuthTextField({
    super.key,
    required this.label,
    this.hint,
    this.icon,
    this.prefixIcon,
    this.onSaved,
    this.validator,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.controller,
    this.suffix,
    this.suffixIcon,
  });

  final String label;
  final String? hint;
  final IconData? icon;
  final IconData? prefixIcon;
  final ValueChanged<String>? onSaved;
  final FormFieldValidator<String>? validator;
  final bool obscureText;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final TextEditingController? controller;
  final Widget? suffix;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final leadingIcon = prefixIcon ?? icon;
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      style: theme.textTheme.bodyLarge,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint ?? label,
        prefixIcon: leadingIcon != null ? Icon(leadingIcon) : null,
        suffixIcon: suffixIcon ?? suffix,
        filled: true,
        fillColor: theme.colorScheme.surfaceContainerHighest.withAlpha(80),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: theme.colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(
            color: theme.colorScheme.outline.withAlpha(100),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: theme.colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: theme.colorScheme.error, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
      ),
      validator: validator,
      onSaved: (value) {
        if (value != null && onSaved != null) {
          onSaved!(value);
        }
      },
    );
  }
}
