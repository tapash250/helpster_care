import 'package:supabase_flutter/supabase_flutter.dart';

/// Repository for notification operations via Supabase with offline fallback.
class NotificationRepository {
  NotificationRepository({SupabaseClient? supabaseClient})
      : _client = supabaseClient;

  final SupabaseClient? _client;

  final List<Map<String, dynamic>> _offlineNotifications =
      <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 'notif-offline-1',
      'title': 'Charity Grant Pending Review',
      'body': 'PAT-2026-000142 (Rahima Begum) requires Admin sign-off.',
      'severity': 'WARNING',
      'is_read': false,
      'created_at': DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
    },
    <String, dynamic>{
      'id': 'notif-offline-2',
      'title': 'Offline Mode Ready',
      'body': 'Apply Supabase migrations to enable live multi-device sync.',
      'severity': 'INFO',
      'is_read': false,
      'created_at': DateTime.now().subtract(const Duration(hours: 4)).toIso8601String(),
    },
  ];

  /// List notifications for the current user.
  Future<List<Map<String, dynamic>>> listNotifications({
    bool? unreadOnly,
    int limit = 50,
    int offset = 0,
  }) async {
    final client = _client;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) {
      return unreadOnly == true
          ? _offlineNotifications.where((n) => n['is_read'] != true).toList()
          : List<Map<String, dynamic>>.from(_offlineNotifications);
    }

    try {
      var query = client
          .from('notifications')
          .select('*')
          .eq('recipient_id', userId);

      if (unreadOnly == true) {
        query = query.eq('is_read', false);
      }

      final response = await query
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);
      return response;
    } catch (_) {
      return unreadOnly == true
          ? _offlineNotifications.where((n) => n['is_read'] != true).toList()
          : List<Map<String, dynamic>>.from(_offlineNotifications);
    }
  }

  /// Get unread count.
  Future<int> getUnreadCount() async {
    final client = _client;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) {
      return _offlineNotifications.where((n) => n['is_read'] != true).length;
    }

    try {
      return await client
          .from('notifications')
          .count(CountOption.exact)
          .eq('recipient_id', userId)
          .eq('is_read', false);
    } catch (_) {
      return _offlineNotifications.where((n) => n['is_read'] != true).length;
    }
  }

  /// Mark a single notification as read.
  Future<void> markAsRead(String notificationId) async {
    final client = _client;
    if (client != null && client.auth.currentUser != null) {
      try {
        await client.from('notifications').update({
          'is_read': true,
          'read_at': DateTime.now().toIso8601String(),
        }).eq('id', notificationId);
        return;
      } catch (_) {
        // Fall through to local update.
      }
    }
    for (final n in _offlineNotifications) {
      if (n['id'] == notificationId) n['is_read'] = true;
    }
  }

  /// Mark all notifications as read.
  Future<void> markAllAsRead() async {
    final client = _client;
    final userId = client?.auth.currentUser?.id;
    if (client != null && userId != null) {
      try {
        await client.from('notifications').update({
          'is_read': true,
          'read_at': DateTime.now().toIso8601String(),
        }).eq('recipient_id', userId).eq('is_read', false);
        return;
      } catch (_) {
        // Fall through to local update.
      }
    }
    for (final n in _offlineNotifications) {
      n['is_read'] = true;
    }
  }

  /// Delete a notification.
  Future<void> deleteNotification(String notificationId) async {
    final client = _client;
    if (client != null && client.auth.currentUser != null) {
      try {
        await client.from('notifications').delete().eq('id', notificationId);
        return;
      } catch (_) {
        // Fall through to local delete.
      }
    }
    _offlineNotifications.removeWhere((n) => n['id'] == notificationId);
  }
}
