import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// --- KEY IMPORTS ---
// Use relative paths to access files in other folders.
import '../../services/cart_service.dart';
import 'product_detail_screen.dart';

class ShopProductsScreen extends StatefulWidget {
  const ShopProductsScreen({Key? key}) : super(key: key);

  @override
  State<ShopProductsScreen> createState() => _ShopProductsScreenState();
}

class _ShopProductsScreenState extends State<ShopProductsScreen> {
  final supabase = Supabase.instance.client;
  final cartService = CartService();

  late Future<List<Map<String, dynamic>>> _productsFuture;
  int _cartItemCount = 0;

  // --- Using your exact colors from login_screen.dart ---
  final Color primaryBlue = const Color(0xFF0A2342);
  final Color accentBlue = const Color(0xFF1877F2);
  final Color lightBlue = const Color(0xFFE3F2FD);

  @override
  void initState() {
    super.initState();
    _productsFuture = fetchProducts();
    _fetchCartCount();
  }

  Future<List<Map<String, dynamic>>> fetchProducts() async {
    try {
      final response = await supabase
          .from('product_master')
          .select()
          .order('name', ascending: true);

      return List<Map<String, dynamic>>.from(response);
    } catch (error) {
      if (mounted) {
        // --- CHANGED to use Dialog ---
        _showErrorDialog('Failed to load products: $error');
      }
      return [];
    }
  }

  Future<void> _fetchCartCount() async {
    try {
      final items = await cartService.getCartItems();
      if (mounted) {
        setState(() {
          _cartItemCount = items.length;
        });
      }
    } catch (e) {
      print('Error fetching cart count: $e');
    }
  }

  // --- MODIFIED to use Dialogs ---
  void handleAddToCart(Map<String, dynamic> product) async {
    try {
      await cartService.addToCart(product);
      // --- CHANGED to use Dialog ---
      _showSuccessDialog('1 product added to cart');
      _fetchCartCount();
    } catch (e) {
      // --- CHANGED to use Dialog ---
      _showErrorDialog('Failed to add product: $e');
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
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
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
        title: const Text('Shop Products'),
        backgroundColor: primaryBlue, // Themed AppBar
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.pushNamed(
                context,
                '/cart',
              ).then((_) => _fetchCartCount());
            },
            icon: Badge(
              label: Text(_cartItemCount.toString()),
              isLabelVisible: _cartItemCount > 0,
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            tooltip: 'View Cart',
          ),
        ],
      ),
      // --- FIX FOR BLACK BACKGROUND ---
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: lightBlue.withOpacity(0.2), // Light blue background
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _productsFuture,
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

            final products = snapshot.data!;
            return GridView.builder(
              padding: const EdgeInsets.all(12.0),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12.0,
                mainAxisSpacing: 12.0,
                childAspectRatio: 0.7, // Keeps the card taller than it is wide
              ),
              itemCount: products.length,
              itemBuilder: (context, index) {
                final product = products[index];

                // --- STYLED PRODUCT CARD ---
                return InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            ProductDetailScreen(product: product),
                      ),
                    );
                  },
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15.0),
                    ),
                    elevation: 3,
                    shadowColor: primaryBlue.withOpacity(0.1),
                    clipBehavior: Clip.antiAlias, // Clips the image
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Product Image
                        Expanded(
                          child: product['image_url'] != null
                              ? Image.network(
                                  product['image_url'],
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      _buildImagePlaceholder(),
                                )
                              : _buildImagePlaceholder(),
                        ),
                        // Product Info
                        Padding(
                          padding: const EdgeInsets.all(10.0),
                          child: Text(
                            product['name'],
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: primaryBlue,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10.0),
                          child: Text(
                            '₹${product['price']}',
                            style: TextStyle(
                              fontSize: 16,
                              color: accentBlue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        // Add to Cart Button
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.add_shopping_cart, size: 18),
                            label: const Text('Add to Cart'),
                            onPressed: () => handleAddToCart(product),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryBlue.withOpacity(0.1),
                              foregroundColor: accentBlue,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  // --- Helper for Image Placeholder ---
  Widget _buildImagePlaceholder() {
    return Container(
      color: Colors.grey.shade200,
      child: Icon(
        Icons.shopping_bag_outlined,
        size: 50,
        color: Colors.grey[400],
      ),
    );
  }

  // --- Helper for Styled Empty State ---
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.storefront_outlined, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No Products Found',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: primaryBlue,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'The admin hasn\'t added any products yet.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.grey[700]),
          ),
        ],
      ),
    );
  }
}
