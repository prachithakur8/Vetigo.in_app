import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'admin_order_detail_screen.dart';

class OrderManagementScreen extends StatefulWidget {
  const OrderManagementScreen({Key? key}) : super(key: key);

  @override
  State<OrderManagementScreen> createState() => _OrderManagementScreenState();
}

class _OrderManagementScreenState extends State<OrderManagementScreen> {
  final supabase = Supabase.instance.client;

  // --- Using your exact colors from login_screen.dart ---
  final Color primaryBlue = const Color(0xFF0A2342);
  final Color accentBlue = const Color(0xFF1877F2);
  final Color lightBlue = const Color(0xFFE3F2FD);

  Future<List<Map<String, dynamic>>> _fetchAllOrders() async {
    return await supabase
        .from('order_transaction')
        .select('*, user_master(name), product_master(name)')
        .order('order_date', ascending: false);
  }

  // -----------------------------------------------------------------
  // ------------------------- UI-ENHANCED ---------------------------
  // -----------------------------------------------------------------
  // ... (all your functions and variables are the same) ...

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Base color
      appBar: AppBar(
        title: const Text('Manage All Orders'),
        backgroundColor: primaryBlue, // Themed AppBar
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      // --- ⬇️ THIS IS THE FIX ⬇️ ---
      body: Container(
        // We add a Container to force the light background color
        width: double.infinity,
        height: double.infinity,
        color: lightBlue.withOpacity(0.2), // Your light blue theme color
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _fetchAllOrders(),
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
              return Center(
                child: Text(
                  'No orders found.',
                  style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                ),
              );
            }

            final orders = snapshot.data!;
            // The rest of your ListView.builder is unchanged
            return ListView.builder(
              padding: const EdgeInsets.all(12.0),
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                final userName = order['user_master']?['name'] ?? 'N/A';
                final productName =
                    order['product_master']?['name'] ?? 'Product Removed';
                final status = order['order_status'] ?? 'pending';

                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  elevation: 3,
                  shadowColor: primaryBlue.withOpacity(0.1),
                  margin: const EdgeInsets.symmetric(vertical: 6.0),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 16,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: primaryBlue.withOpacity(0.1),
                      child: Icon(
                        Icons.receipt_long_outlined,
                        color: primaryBlue,
                      ),
                    ),
                    title: Text(
                      'Order #${order['order_id']} by $userName',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    subtitle: Text(
                      'Product: $productName',
                      style: TextStyle(color: Colors.grey[700]),
                    ),
                    trailing: _buildStatusChip(status), // Styled status chip
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AdminOrderDetailScreen(
                            orderId: order['order_id'],
                          ),
                        ),
                      ).then((_) {
                        setState(() {});
                      });
                    },
                  ),
                );
              },
            );
          },
        ),
      ),
      // --- ⬆️ END OF FIX ⬆️ ---
    );
  }

  // ... (your _buildStatusChip function is unchanged) ...
  /// Helper widget to create a styled chip for the order status
  Widget _buildStatusChip(String status) {
    Color chipColor;
    Color textColor = Colors.white;
    IconData iconData;

    switch (status.toLowerCase()) {
      case 'shipped':
      case 'completed':
      case 'paid':
        chipColor = Colors.green;
        iconData = Icons.check_circle_outline;
        break;
      case 'cancelled':
        chipColor = Colors.red;
        iconData = Icons.cancel_outlined;
        break;
      case 'pending':
      default:
        chipColor = Colors.orange;
        iconData = Icons.hourglass_empty;
    }

    // This code is identical to before, just structured
    // to make the analyzer happy.
    return Chip(
      avatar: Icon(iconData, color: textColor, size: 16),
      label: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
      backgroundColor: chipColor,
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
    );
  }
} // This should be the last '}' in your file
