import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Settings state model (Riverpod 3 immutable state).
@immutable
class SettingsState {
  const SettingsState({
    this.notifyOnApproval = true,
    this.notifyOnFollowup = true,
    this.notifyOnTreatmentUpdate = true,
    this.notifyOnMessage = true,
    this.pushEnabled = true,
    this.emailDigest = false,
    this.appVersion = '2.0.0+2',
  });

  final bool notifyOnApproval;
  final bool notifyOnFollowup;
  final bool notifyOnTreatmentUpdate;
  final bool notifyOnMessage;
  final bool pushEnabled;
  final bool emailDigest;
  final String appVersion;

  SettingsState copyWith({
    bool? notifyOnApproval,
    bool? notifyOnFollowup,
    bool? notifyOnTreatmentUpdate,
    bool? notifyOnMessage,
    bool? pushEnabled,
    bool? emailDigest,
    String? appVersion,
  }) {
    return SettingsState(
      notifyOnApproval: notifyOnApproval ?? this.notifyOnApproval,
      notifyOnFollowup: notifyOnFollowup ?? this.notifyOnFollowup,
      notifyOnTreatmentUpdate:
          notifyOnTreatmentUpdate ?? this.notifyOnTreatmentUpdate,
      notifyOnMessage: notifyOnMessage ?? this.notifyOnMessage,
      pushEnabled: pushEnabled ?? this.pushEnabled,
      emailDigest: emailDigest ?? this.emailDigest,
      appVersion: appVersion ?? this.appVersion,
    );
  }
}

/// Riverpod 3 [Notifier] managing user notification & app settings.
class SettingsNotifier extends Notifier<SettingsState> {
  @override
  SettingsState build() => const SettingsState();

  void toggleApprovalNotifications() {
    state = state.copyWith(notifyOnApproval: !state.notifyOnApproval);
  }

  void toggleFollowupNotifications() {
    state = state.copyWith(notifyOnFollowup: !state.notifyOnFollowup);
  }

  void toggleTreatmentNotifications() {
    state = state.copyWith(
      notifyOnTreatmentUpdate: !state.notifyOnTreatmentUpdate,
    );
  }

  void toggleMessageNotifications() {
    state = state.copyWith(notifyOnMessage: !state.notifyOnMessage);
  }

  void togglePushEnabled() {
    state = state.copyWith(pushEnabled: !state.pushEnabled);
  }

  void toggleEmailDigest() {
    state = state.copyWith(emailDigest: !state.emailDigest);
  }

  void resetDefaults() {
    state = const SettingsState();
  }
}

/// Riverpod 3 provider for [SettingsNotifier].
final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(
  SettingsNotifier.new,
);
