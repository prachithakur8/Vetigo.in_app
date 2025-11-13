import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final supabase = Supabase.instance.client;

  // --- Using your exact colors from login_screen.dart ---
  final Color primaryBlue = const Color(0xFF0A2342);
  final Color accentBlue = const Color(0xFF1877F2);
  final Color lightBlue = const Color(0xFFE3F2FD);

  /// Fetches all notifications for the user
  Future<List<Map<String, dynamic>>> _fetchNotifications() async {
    final userId = supabase.auth.currentUser!.id;
    final response = await supabase
        .from('notification_transaction')
        .select()
        .eq('user_id', userId)
        .order('notif_date', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  /// Marks a single notification as read
  Future<void> _markAsRead(int notificationId, bool isAlreadyRead) async {
    if (isAlreadyRead) return;

    try {
      await supabase
          .from('notification_transaction')
          .update({'is_read': true})
          .eq('notif_id', notificationId);

      // Refresh the screen
      setState(() {});
    } catch (e) {
      if (mounted) {
        // --- CHANGED to use Dialog ---
        _showErrorDialog('Error: $e');
      }
    }
  }

  // --- Helper Function for Dialogs (NEW) ---
  void _showErrorDialog(String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Text('Error', style: TextStyle(color: Colors.red.shade700)),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('OK', style: TextStyle(color: primaryBlue)),
          ),
        ],
      ),
    );
  }

  // -----------------------------------------------------------------
  // ------------------------- UI-ENHANCED ---------------------------
  // -----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Base color
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: primaryBlue, // Themed AppBar
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      // --- FIX FOR BLACK BACKGROUND ---
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: lightBlue.withOpacity(0.2), // Light blue background
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _fetchNotifications(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(color: accentBlue),
              );
            }
            if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              // --- STYLED EMPTY STATE ---
              return _buildEmptyState();
            }

            final notifications = snapshot.data!;
            return RefreshIndicator(
              onRefresh: () async {
                setState(() {}); // Re-run the _fetchNotifications future
              },
              child: ListView.builder(
                padding: const EdgeInsets.all(12.0), // Added padding
                itemCount: notifications.length,
                itemBuilder: (context, index) {
                  final notif = notifications[index];
                  final bool isRead = notif['is_read'] ?? false;

                  // --- STYLED CARD & LISTTILE ---
                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    elevation: 3,
                    // 1. Change color if read
                    color: isRead ? Colors.white : lightBlue.withOpacity(0.5),
                    shadowColor: primaryBlue.withOpacity(0.1),
                    margin: const EdgeInsets.symmetric(vertical: 6.0),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 16,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: isRead
                            ? Colors.grey[200]
                            : accentBlue.withOpacity(0.1),
                        child: Icon(
                          isRead
                              ? Icons.mark_email_read_outlined
                              : Icons.mark_email_unread,
                          color: isRead ? Colors.grey[600] : accentBlue,
                        ),
                      ),
                      title: Text(
                        notif['notif_message'],
                        style: TextStyle(
                          fontWeight: isRead
                              ? FontWeight.normal
                              : FontWeight.w600,
                          color: isRead ? Colors.grey[700] : primaryBlue,
                        ),
                      ),
                      subtitle: Text(
                        notif['notif_date'].toString().substring(0, 10),
                      ),
                      // 2. Add the onTap handler to mark as read
                      onTap: () => _markAsRead(notif['notif_id'], isRead),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  // --- Helper for Styled Empty State ---
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_off_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Notifications',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: primaryBlue,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Updates from your vet and orders\nwill appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.grey[700]),
          ),
        ],
      ),
    );
  }
}
