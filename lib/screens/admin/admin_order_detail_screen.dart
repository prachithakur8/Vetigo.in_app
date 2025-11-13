import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/notification_service.dart';

class AdminOrderDetailScreen extends StatefulWidget {
  final int orderId;
  const AdminOrderDetailScreen({required this.orderId, Key? key})
    : super(key: key);

  @override
  State<AdminOrderDetailScreen> createState() => _AdminOrderDetailScreenState();
}

class _AdminOrderDetailScreenState extends State<AdminOrderDetailScreen> {
  final supabase = Supabase.instance.client;
  late Future<Map<String, dynamic>> _orderFuture;

  // --- Your App's Colors ---
  final Color primaryBlue = const Color(0xFF0A2342);
  final Color accentBlue = const Color(0xFF1877F2);
  final Color lightBlue = const Color(0xFFE3F2FD);

  @override
  void initState() {
    super.initState();
    _orderFuture = _fetchOrderDetails();
  }

  // --- (Your logic functions _fetchOrderDetails, _updateStatus, _showShippingDialog are unchanged) ---
  Future<Map<String, dynamic>> _fetchOrderDetails() async {
    try {
      final response = await supabase
          .from('order_transaction')
          .select(
            '*, user_master(name, email, phone), product_master(name, price, image_url)',
          )
          .eq('order_id', widget.orderId)
          .single();
      return response;
    } catch (e) {
      throw Exception('Failed to load order details: $e');
    }
  }

  Future<void> _updateStatus(String newStatus, String customerUserId) async {
    String shippingMessage =
        "Your order status has been updated to $newStatus.";

    if (newStatus == 'shipped') {
      final days = await _showShippingDialog();
      if (days == null || days.isEmpty) return; // Admin cancelled
      shippingMessage =
          "Your order has been shipped and will arrive in $days days!";
    }

    try {
      await supabase
          .from('order_transaction')
          .update({'order_status': newStatus})
          .eq('order_id', widget.orderId);

      print("--- 1. Order status updated in database ---");
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('🔴 FAILED TO UPDATE ORDER: $e'),
          backgroundColor: Colors.red,
        ),
      );
      return; // Stop if this fails
    }

    try {
      await NotificationService().createNotification(
        message: shippingMessage,
        userId: customerUserId,
      );

      print("--- 2. Notification created successfully ---");
    } catch (e) {
      print("--- 🔴 FAILED TO CREATE NOTIFICATION: $e ---");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('🔴 FAILED TO NOTIFY: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }

    print("--- 3. Refreshing screen (calling setState) ---");
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Order status updated!'),
        backgroundColor: Colors.green,
      ),
    );

    setState(() {
      _orderFuture = _fetchOrderDetails();
    });
  }

  Future<String?> _showShippingDialog() {
    final daysController = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: const Text('Shipping Details'),
          content: TextField(
            controller: daysController,
            decoration: InputDecoration(
              labelText: 'Estimated delivery days',
              hintText: 'e.g., "5"',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: accentBlue, width: 2),
              ),
            ),
            keyboardType: TextInputType.number,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Cancel', style: TextStyle(color: Colors.grey[600])),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                Navigator.of(context).pop(daysController.text.trim());
              },
              child: const Text('Confirm & Send'),
            ),
          ],
        );
      },
    );
  }
  // --- (End of logic functions) ---

  // -----------------------------------------------------------------
  // ------------------------- UI-ENHANCED ---------------------------
  // -----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Base color
      appBar: AppBar(
        title: Text('Order #${widget.orderId}'),
        backgroundColor: primaryBlue, // Themed AppBar
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      // --- ⬇️ FIX FOR BLACK BACKGROUND ⬇️ ---
      body: Container(
        // This Container forces the light blue background
        width: double.infinity,
        height: double.infinity,
        color: lightBlue.withOpacity(0.2),
        child: FutureBuilder<Map<String, dynamic>>(
          future: _orderFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(color: accentBlue),
              );
            }
            if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            }
            if (!snapshot.hasData) {
              return const Center(child: Text('Order not found.'));
            }

            final order = snapshot.data!;
            final user = order['user_master'] ?? {};
            final product = order['product_master'] ?? {};
            final currentStatus = order['order_status'] ?? 'pending';

            // The ListView is now a child of the Container
            return ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                _buildDetailCard(
                  context,
                  title: 'Customer Details',
                  icon: Icons.person_outline,
                  children: [
                    _buildDetailRow('Name', user['name'] ?? 'N/A'),
                    _buildDetailRow('Email', user['email'] ?? 'N/A'),
                    _buildDetailRow('Phone', user['phone'] ?? 'N/A'),
                  ],
                ),
                _buildDetailCard(
                  context,
                  title: 'Product Details',
                  icon: Icons.shopping_bag_outlined,
                  children: [
                    if (product['image_url'] != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            product['image_url'],
                            height: 100,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    _buildDetailRow(
                      'Product',
                      product['name'] ?? 'Product Removed',
                    ),
                    _buildDetailRow('Quantity', order['quantity'].toString()),
                    _buildDetailRow(
                      'Unit Price',
                      '₹${product['price'] ?? 0.0}',
                    ),
                    _buildDetailRow(
                      'Total',
                      '₹${order['total_price']}',
                      isTotal: true,
                    ),
                  ],
                ),
                _buildDetailCard(
                  context,
                  title: 'Update Status',
                  icon: Icons.local_shipping_outlined,
                  children: [
                    _buildDetailRow(
                      'Current Status',
                      currentStatus.toUpperCase(),
                      isStatus: true,
                    ),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<String>(
                      value: currentStatus,
                      decoration: InputDecoration(
                        labelText: 'Change Status',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: accentBlue, width: 2),
                        ),
                      ),
                      items:
                          [
                                'pending',
                                'paid',
                                'shipped',
                                'completed',
                                'cancelled',
                              ]
                              .map(
                                (status) => DropdownMenuItem(
                                  value: status,
                                  child: Text(status.toUpperCase()),
                                ),
                              )
                              .toList(),
                      onChanged: (value) {
                        final String customerId = order['user_id'];

                        // 2. Check if it's null before proceeding
                        /*if (customerId == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Error: Customer ID not found. Cannot update.',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }*/
                        if (value != null && value != currentStatus) {
                          _updateStatus(value, customerId);
                        }
                      },
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
      // --- ⬆️ END OF FIX ⬆️ ---
    );
  }

  // --- (Your _buildDetailCard and _buildDetailRow helper widgets are unchanged) ---
  Widget _buildDetailCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15.0)),
      elevation: 3,
      shadowColor: primaryBlue.withOpacity(0.1),
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: primaryBlue, size: 24),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: primaryBlue,
                  ),
                ),
              ],
            ),
            const Divider(height: 24, thickness: 1),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value, {
    bool isStatus = false,
    bool isTotal = false,
  }) {
    Color valueColor = Colors.black87;
    FontWeight valueWeight = FontWeight.normal;

    if (isStatus) {
      valueColor = Colors.orange;
      if (value.toLowerCase() == 'completed' ||
          value.toLowerCase() == 'shipped' ||
          value.toLowerCase() == 'paid') {
        valueColor = Colors.green;
      }
      if (value.toLowerCase() == 'cancelled') valueColor = Colors.red;
      valueWeight = FontWeight.bold;
    } else if (isTotal) {
      valueColor = primaryBlue;
      valueWeight = FontWeight.bold;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$label:',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 16,
                color: valueColor,
                fontWeight: valueWeight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
