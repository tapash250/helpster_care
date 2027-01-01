import 'package:material_ui/material_ui.dart';

/// Semantic color tokens for Helpster Care v2.0.0 — matched to the official
/// Helpster Care reference visual system (Light Alabaster & Dark Forest).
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
    required this.canvas,
    required this.shell,
    required this.card,
    required this.subcard,
    required this.borderStrong,
    required this.ink,
    required this.muted,
    required this.subtle,
    required this.brandTeal,
    required this.brandTealBright,
    required this.brandTealSoft,
    required this.brandTealBorder,
    required this.heroStart,
    required this.heroMid,
    required this.heroEnd,
    required this.heroBorder,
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

  // Reference prototype surface & hero tokens
  final Color canvas;
  final Color shell;
  final Color card;
  final Color subcard;
  final Color borderStrong;
  final Color ink;
  final Color muted;
  final Color subtle;
  final Color brandTeal;
  final Color brandTealBright;
  final Color brandTealSoft;
  final Color brandTealBorder;
  final Color heroStart;
  final Color heroMid;
  final Color heroEnd;
  final Color heroBorder;

  /// Light mode semantic tokens matching `res/values/colors.xml` & `UiTokens.Palette.light()`.
  static const HelpsterColors light = HelpsterColors(
    success: Color(0xFF15803D),
    onSuccess: Color(0xFFFFFFFF),
    warning: Color(0xFFB45309),
    onWarning: Color(0xFFFFFFFF),
    danger: Color(0xFFDC2626),
    onDanger: Color(0xFFFFFFFF),
    info: Color(0xFF1D4ED8),
    onInfo: Color(0xFFFFFFFF),
    icuLock: Color(0xFF7C3AED),
    aiAccent: Color(0xFF0E7C7B),
    aiGlow: Color(0xFFF59E0B),
    toggleTrack: Color(0xFFD8ECE8),
    toggleKnob: Color(0xFFFFFFFF),
    stripeTrack: Color(0xFFE6F4F3),
    stripeFill: Color(0xFF0E7C7B),
    borderSubtle: Color(0xFFE5EAEE),
    canvas: Color(0xFFEEF1F4),
    shell: Color(0xFFF7F9FA),
    card: Color(0xFFFFFFFF),
    subcard: Color(0xFFF8FAFB),
    borderStrong: Color(0xFFCFD9DF),
    ink: Color(0xFF10201F),
    muted: Color(0xFF5C6F6D),
    subtle: Color(0xFF7F918F),
    brandTeal: Color(0xFF0E7C7B),
    brandTealBright: Color(0xFF5EEAD4),
    brandTealSoft: Color(0xFFE6F4F3),
    brandTealBorder: Color(0xFFB5DDDA),
    heroStart: Color(0xFF062825),
    heroMid: Color(0xFF0B3C37),
    heroEnd: Color(0xFF09302C),
    heroBorder: Color(0xFF18544E),
  );

  /// Dark mode semantic tokens matching `res/values-night/colors.xml` & `UiTokens.Palette.dark()`.
  static const HelpsterColors dark = HelpsterColors(
    success: Color(0xFF86EFAC),
    onSuccess: Color(0xFF042F26),
    warning: Color(0xFFFCD34D),
    onWarning: Color(0xFF2D1B00),
    danger: Color(0xFFFCA5A5),
    onDanger: Color(0xFF3B0A0A),
    info: Color(0xFF93C5FD),
    onInfo: Color(0xFF06253A),
    icuLock: Color(0xFFA78BFA),
    aiAccent: Color(0xFF5EEAD4),
    aiGlow: Color(0xFFF59E0B),
    toggleTrack: Color(0xFF0A3833),
    toggleKnob: Color(0xFF1C665D),
    stripeTrack: Color(0xFF164844),
    stripeFill: Color(0xFF14B8A6),
    borderSubtle: Color(0xFF203634),
    canvas: Color(0xFF091111),
    shell: Color(0xFF0E1818),
    card: Color(0xFF132120),
    subcard: Color(0xFF182A29),
    borderStrong: Color(0xFF2E4B48),
    ink: Color(0xFFEDF4F3),
    muted: Color(0xFF9AB0AD),
    subtle: Color(0xFF768F8C),
    brandTeal: Color(0xFF0E7C7B),
    brandTealBright: Color(0xFF5EEAD4),
    brandTealSoft: Color(0xFF133634),
    brandTealBorder: Color(0xFF1F5A56),
    heroStart: Color(0xFF062825),
    heroMid: Color(0xFF0B3C37),
    heroEnd: Color(0xFF09302C),
    heroBorder: Color(0xFF18544E),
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
    Color? canvas,
    Color? shell,
    Color? card,
    Color? subcard,
    Color? borderStrong,
    Color? ink,
    Color? muted,
    Color? subtle,
    Color? brandTeal,
    Color? brandTealBright,
    Color? brandTealSoft,
    Color? brandTealBorder,
    Color? heroStart,
    Color? heroMid,
    Color? heroEnd,
    Color? heroBorder,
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
      canvas: canvas ?? this.canvas,
      shell: shell ?? this.shell,
      card: card ?? this.card,
      subcard: subcard ?? this.subcard,
      borderStrong: borderStrong ?? this.borderStrong,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      subtle: subtle ?? this.subtle,
      brandTeal: brandTeal ?? this.brandTeal,
      brandTealBright: brandTealBright ?? this.brandTealBright,
      brandTealSoft: brandTealSoft ?? this.brandTealSoft,
      brandTealBorder: brandTealBorder ?? this.brandTealBorder,
      heroStart: heroStart ?? this.heroStart,
      heroMid: heroMid ?? this.heroMid,
      heroEnd: heroEnd ?? this.heroEnd,
      heroBorder: heroBorder ?? this.heroBorder,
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
      canvas: Color.lerp(canvas, other.canvas, t)!,
      shell: Color.lerp(shell, other.shell, t)!,
      card: Color.lerp(card, other.card, t)!,
      subcard: Color.lerp(subcard, other.subcard, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      subtle: Color.lerp(subtle, other.subtle, t)!,
      brandTeal: Color.lerp(brandTeal, other.brandTeal, t)!,
      brandTealBright: Color.lerp(brandTealBright, other.brandTealBright, t)!,
      brandTealSoft: Color.lerp(brandTealSoft, other.brandTealSoft, t)!,
      brandTealBorder: Color.lerp(brandTealBorder, other.brandTealBorder, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroMid: Color.lerp(heroMid, other.heroMid, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      heroBorder: Color.lerp(heroBorder, other.heroBorder, t)!,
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
