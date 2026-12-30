import 'package:material_ui/material_ui.dart';

/// Semantic color tokens for Helpster Care v2.0.0.
///
/// Consumed exclusively via `Theme.of(context).extension<HelpsterColors>()!`
/// so widgets never hardcode raw `Colors.*` values (AGENTS.md §8).
@immutable
class HelpsterColors extends ThemeExtension<HelpsterColors> {
  const HelpsterColors({
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.onWarning,
    required this.danger,
    required this.onDanger,
    required this.info,
    required this.onInfo,
    required this.icuLock,
    required this.aiAccent,
    required this.aiGlow,
    required this.toggleTrack,
    required this.toggleKnob,
    required this.stripeTrack,
    required this.stripeFill,
    required this.borderSubtle,
  });

  final Color success;
  final Color onSuccess;
  final Color warning;
  final Color onWarning;
  final Color danger;
  final Color onDanger;
  final Color info;
  final Color onInfo;
  final Color icuLock;
  final Color aiAccent;
  final Color aiGlow;
  final Color toggleTrack;
  final Color toggleKnob;
  final Color stripeTrack;
  final Color stripeFill;
  final Color borderSubtle;

  /// Light mode semantic tokens (Sea-Glass Mint & Clinical Emerald).
  static const HelpsterColors light = HelpsterColors(
    success: Color(0xFF0F8B6D),
    onSuccess: Color(0xFFFFFFFF),
    warning: Color(0xFFD97706),
    onWarning: Color(0xFFFFFFFF),
    danger: Color(0xFFDC2626),
    onDanger: Color(0xFFFFFFFF),
    info: Color(0xFF0284C7),
    onInfo: Color(0xFFFFFFFF),
    icuLock: Color(0xFF7C3AED),
    aiAccent: Color(0xFF0E7C7B),
    aiGlow: Color(0xFFF59E0B),
    toggleTrack: Color(0xFFD6ECE8),
    toggleKnob: Color(0xFFFFFFFF),
    stripeTrack: Color(0xFFE5F1EF),
    stripeFill: Color(0xFF0E7C7B),
    borderSubtle: Color(0xFFCCE0DD),
  );

  /// Dark mode semantic tokens (Forest Emerald & Luminous Amber).
  static const HelpsterColors dark = HelpsterColors(
    success: Color(0xFF34D399),
    onSuccess: Color(0xFF042F26),
    warning: Color(0xFFFBBF24),
    onWarning: Color(0xFF2D1B00),
    danger: Color(0xFFF87171),
    onDanger: Color(0xFF3B0A0A),
    info: Color(0xFF38BDF8),
    onInfo: Color(0xFF06253A),
    icuLock: Color(0xFFA78BFA),
    aiAccent: Color(0xFF14B8A6),
    aiGlow: Color(0xFFF59E0B),
    toggleTrack: Color(0xFF0A3D38),
    toggleKnob: Color(0xFF062825),
    stripeTrack: Color(0xFF103431),
    stripeFill: Color(0xFF14B8A6),
    borderSubtle: Color(0xFF1C4E49),
  );

  @override
  HelpsterColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? warning,
    Color? onWarning,
    Color? danger,
    Color? onDanger,
    Color? info,
    Color? onInfo,
    Color? icuLock,
    Color? aiAccent,
    Color? aiGlow,
    Color? toggleTrack,
    Color? toggleKnob,
    Color? stripeTrack,
    Color? stripeFill,
    Color? borderSubtle,
  }) {
    return HelpsterColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      danger: danger ?? this.danger,
      onDanger: onDanger ?? this.onDanger,
      info: info ?? this.info,
      onInfo: onInfo ?? this.onInfo,
      icuLock: icuLock ?? this.icuLock,
      aiAccent: aiAccent ?? this.aiAccent,
      aiGlow: aiGlow ?? this.aiGlow,
      toggleTrack: toggleTrack ?? this.toggleTrack,
      toggleKnob: toggleKnob ?? this.toggleKnob,
      stripeTrack: stripeTrack ?? this.stripeTrack,
      stripeFill: stripeFill ?? this.stripeFill,
      borderSubtle: borderSubtle ?? this.borderSubtle,
    );
  }

  @override
  HelpsterColors lerp(ThemeExtension<HelpsterColors>? other, double t) {
    if (other is! HelpsterColors) return this;
    return HelpsterColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      onDanger: Color.lerp(onDanger, other.onDanger, t)!,
      info: Color.lerp(info, other.info, t)!,
      onInfo: Color.lerp(onInfo, other.onInfo, t)!,
      icuLock: Color.lerp(icuLock, other.icuLock, t)!,
      aiAccent: Color.lerp(aiAccent, other.aiAccent, t)!,
      aiGlow: Color.lerp(aiGlow, other.aiGlow, t)!,
      toggleTrack: Color.lerp(toggleTrack, other.toggleTrack, t)!,
      toggleKnob: Color.lerp(toggleKnob, other.toggleKnob, t)!,
      stripeTrack: Color.lerp(stripeTrack, other.stripeTrack, t)!,
      stripeFill: Color.lerp(stripeFill, other.stripeFill, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
    );
  }
}

/// Convenience accessor for semantic Helpster colors on [BuildContext].
extension HelpsterThemeContextX on BuildContext {
  HelpsterColors get helpsterColors {
    return Theme.of(this).extension<HelpsterColors>() ??
        (Theme.of(this).brightness == Brightness.dark
            ? HelpsterColors.dark
            : HelpsterColors.light);
  }
}
