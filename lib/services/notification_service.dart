import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationService {
  final supabase = Supabase.instance.client;

  /// Creates a new notification for a specific user.
  /// If no userId is provided, it defaults to the currently logged-in user.
  Future<void> createNotification({
    required String message,
    String? userId,
  }) async {
    final targetUserId = userId ?? supabase.auth.currentUser?.id;

    if (targetUserId == null) {
      // Don't try to create a notification if no one is logged in
      return;
    }

    try {
      await supabase.from('notification_transaction').insert({
        'user_id': targetUserId,
        'notif_message': message,
        'notif_date': DateTime.now().toIso8601String(),
        'is_read': false,
      });
    } catch (e) {
      // It's okay to fail silently here, as a notification is
      // a non-critical feature. We can just print the error.
      print('🔴 Error creating notification: $e');
      rethrow;
    }
  }
}
