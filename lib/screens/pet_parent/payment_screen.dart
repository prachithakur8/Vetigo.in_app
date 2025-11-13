import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/cart_service.dart';
import '../../services/notification_service.dart';

class PaymentScreen extends StatefulWidget {
  final double totalPrice;
  final Map<String, String> shippingDetails; // Pass shipping details

  const PaymentScreen({
    required this.totalPrice,
    required this.shippingDetails,
    Key? key,
  }) : super(key: key);

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _cartService = CartService();
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;

  // --- Using your exact colors from login_screen.dart ---
  final Color primaryBlue = const Color(0xFF0A2342);
  final Color accentBlue = const Color(0xFF1877F2);
  final Color lightBlue = const Color(0xFFE3F2FD);

  // --- MODIFIED to use Dialogs ---
  Future<void> _confirmPaymentAndPlaceOrder() async {
    setState(() => _isLoading = true);

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        throw Exception('User is not logged in.');
      }

      final cartItems = await _cartService.getCartItems();
      if (cartItems.isEmpty) {
        throw Exception('Your cart is empty.');
      }

      final List<Map<String, dynamic>> ordersToInsert = [];
      // final String shippingAddress =
      //     "${widget.shippingDetails['address']}, ${widget.shippingDetails['city']}, ${widget.shippingDetails['postalCode']}";

      for (var item in cartItems) {
        final price = (item['product_master']?['price'] ?? 0.0) as num;
        final quantity = (item['quantity'] ?? 0) as num;

        ordersToInsert.add({
          'user_id': user.id,
          'product_id': item['product_master']['product_id'],
          'quantity': quantity,
          'total_price': price * quantity,
          'order_date': DateTime.now().toIso8601String(),
          'order_status': 'paid', // Simulate successful payment
        });
      }

      await _supabase.from('order_transaction').insert(ordersToInsert);

      await NotificationService().createNotification(
        message:
            "Your order for ₹${widget.totalPrice.toStringAsFixed(2)} has been confirmed!",
      );

      await _cartService.clearCart();

      // --- CHANGED to use Dialog ---
      if (mounted) {
        _showSuccessDialog('Order placed successfully! (Demo Payment)');
      }
    } catch (e) {
      if (mounted) {
        // --- CHANGED to use Dialog ---
        _showErrorDialog('Error placing order: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // --- Helper Functions for Dialogs (NEW) ---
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

  void _showSuccessDialog(String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 10),
            Text('Success!', style: TextStyle(color: primaryBlue)),
          ],
        ),
        content: Text(message),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.of(ctx).pop(); // Close dialog
              // Navigate back to the main dashboard and remove all previous routes
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text('Go to Dashboard'),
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
        title: const Text('Confirm Payment'),
        backgroundColor: primaryBlue, // Themed AppBar
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      // --- FIX FOR BLACK BACKGROUND ---
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: lightBlue.withOpacity(0.2), // Light blue background
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- STYLED CARD ---
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15.0),
                ),
                elevation: 4,
                shadowColor: primaryBlue.withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      Text(
                        'Total Amount Due:',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '₹${widget.totalPrice.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: accentBlue,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        '(This is a demo payment screen. No real payment will be processed.)',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(), // Pushes the button to the bottom
              // --- STYLED BUTTON (from login screen) ---
              Container(
                width: double.infinity,
                height: 56,
                decoration: BoxDecoration(
                  // Use green for payment confirmation
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.green.withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: _isLoading ? null : _confirmPaymentAndPlaceOrder,
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Confirm & Place Order',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 20), // Space at the bottom
            ],
          ),
        ),
      ),
    );
  }
}
