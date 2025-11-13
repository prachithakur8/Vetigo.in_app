import 'package:supabase_flutter/supabase_flutter.dart';

class CartService {
  final supabase = Supabase.instance.client;

  /// Add product to cart for current user
  Future<void> addToCart(Map<String, dynamic> product) async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      throw Exception("User not logged in");
    }

    // Check if product already in cart
    final existing = await supabase
        .from('cart')
        .select()
        .eq('user_id', user.id)
        .eq('product_id', product['product_id'])
        .maybeSingle();

    if (existing != null) {
      // Update quantity
      final newQuantity = (existing['quantity'] ?? 1) + 1;
      await supabase
          .from('cart')
          .update({'quantity': newQuantity})
          .eq('id', existing['id']);
    } else {
      // Insert new
      await supabase.from('cart').insert({
        'user_id': user.id,
        'product_id': product['product_id'],
        'quantity': 1,
      });
    }
  }

  /// Get cart items for current user
  Future<List<Map<String, dynamic>>> getCartItems() async {
    final user = supabase.auth.currentUser;
    if (user == null) return [];

    // This query joins 'cart' with 'product_master' to get product details
    final response = await supabase
        .from('cart')
        .select(
          'id, quantity, product_master(product_id, name, price, image_url)',
        )
        .eq('user_id', user.id);

    return List<Map<String, dynamic>>.from(response);
  }

  /// Remove item from cart
  Future<void> removeFromCart(String cartId) async {
    await supabase.from('cart').delete().eq('id', cartId);
  }

  /// Clear cart after checkout
  Future<void> clearCart() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    await supabase.from('cart').delete().eq('user_id', user.id);
  }
}
