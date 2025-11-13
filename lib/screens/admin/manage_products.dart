import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class ManageProductsScreen extends StatefulWidget {
  const ManageProductsScreen({super.key});

  @override
  State<ManageProductsScreen> createState() => _ManageProductsScreenState();
}

class _ManageProductsScreenState extends State<ManageProductsScreen> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> products = [];
  bool loading = true;
  final String _productBucket =
      'product_image'; // Your Supabase Storage bucket name

  // --- Using your exact colors from login_screen.dart ---
  final Color primaryBlue = const Color(0xFF0A2342);
  final Color accentBlue = const Color(0xFF1877F2);
  final Color lightBlue = const Color(0xFFE3F2FD);

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  /// READ: Fetches all products from the database
  Future<void> fetchProducts() async {
    setState(() => loading = true);
    try {
      final response = await supabase
          .from('product_master')
          .select()
          .order('product_id');
      if (mounted) {
        setState(() {
          products = List<Map<String, dynamic>>.from(response);
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => loading = false);
        _showError('Error fetching products: $e');
      }
    }
  }

  /// Helper: Uploads an image file to Supabase Storage
  Future<String?> uploadImage(File file) async {
    try {
      final fileExtension = file.path.split('.').last;
      final fileName = "${const Uuid().v4()}.$fileExtension";

      print('Attempting to upload $fileName to bucket: $_productBucket'); // Log
      await supabase.storage.from(_productBucket).upload(fileName, file);
      print('Upload successful'); // Log

      final imageUrl = supabase.storage
          .from(_productBucket)
          .getPublicUrl(fileName);
      return imageUrl;
    } catch (e) {
      print(
        '🔴 Storage upload failed: ${e.runtimeType} - $e',
      ); // Log specific error
      _showError("Image upload failed: $e");
      return null;
    }
  }

  /// CREATE: Shows a dialog to add a new product
  Future<void> addProductDialog() async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final priceController = TextEditingController();
    final stockController = TextEditingController();
    File? selectedImage;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          // ----------------- STYLED DIALOG -----------------
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15.0),
            ),
            title: Text(
              "Add New Product",
              style: TextStyle(color: primaryBlue),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildDialogTextField(
                    controller: nameController,
                    label: "Name",
                    icon: Icons.shopping_bag_outlined,
                  ),
                  _buildDialogTextField(
                    controller: descriptionController,
                    label: "Description",
                    icon: Icons.description_outlined,
                  ),
                  _buildDialogTextField(
                    controller: priceController,
                    label: "Price",
                    icon: Icons.currency_rupee,
                    keyboardType: TextInputType.number,
                  ),
                  _buildDialogTextField(
                    controller: stockController,
                    label: "Stock Quantity",
                    icon: Icons.inventory_2_outlined,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  // Styled Image Picker
                  Container(
                    width: double.infinity,
                    height: 150,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: selectedImage != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              selectedImage!,
                              height: 150,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          )
                        : Center(
                            child: Text(
                              "No image selected",
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: accentBlue,
                      side: BorderSide(color: accentBlue),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.image_outlined),
                    label: const Text("Pick Image"),
                    onPressed: () async {
                      final picker = ImagePicker();
                      final picked = await picker.pickImage(
                        source: ImageSource.gallery,
                        imageQuality: 70,
                      );
                      if (picked != null) {
                        setStateDialog(() {
                          selectedImage = File(picked.path);
                        });
                      }
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  "Cancel",
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () async {
                  if (nameController.text.isEmpty ||
                      priceController.text.isEmpty ||
                      stockController.text.isEmpty) {
                    _showError("Please fill all fields");
                    return;
                  }

                  String? imageUrl;
                  if (selectedImage != null) {
                    imageUrl = await uploadImage(selectedImage!);
                  }

                  try {
                    await supabase.from('product_master').insert({
                      'name': nameController.text,
                      'description': descriptionController.text,
                      'price': double.tryParse(priceController.text) ?? 0,
                      'stock_quantity': int.tryParse(stockController.text) ?? 0,
                      'image_url': imageUrl,
                    });

                    if (context.mounted) Navigator.pop(context);
                    fetchProducts(); // Refresh the list
                  } catch (e) {
                    _showError('Error adding product: $e');
                  }
                },
                child: const Text("Add"),
              ),
            ],
          );
          // ----------------- END STYLED DIALOG -----------------
        },
      ),
    );
  }

  /// UPDATE: Shows a dialog to edit an existing product
  Future<void> showEditDialog(Map<String, dynamic> product) async {
    final nameController = TextEditingController(text: product['name']);
    final descriptionController = TextEditingController(
      text: product['description'],
    );
    final priceController = TextEditingController(
      text: product['price'].toString(),
    );
    final stockController = TextEditingController(
      text: product['stock_quantity'].toString(),
    );

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        // ----------------- STYLED DIALOG -----------------
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15.0),
        ),
        title: Text("Edit Product", style: TextStyle(color: primaryBlue)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDialogTextField(
                controller: nameController,
                label: "Name",
                icon: Icons.shopping_bag_outlined,
              ),
              _buildDialogTextField(
                controller: descriptionController,
                label: "Description",
                icon: Icons.description_outlined,
              ),
              _buildDialogTextField(
                controller: priceController,
                label: "Price",
                icon: Icons.currency_rupee,
                keyboardType: TextInputType.number,
              ),
              _buildDialogTextField(
                controller: stockController,
                label: "Stock Quantity",
                icon: Icons.inventory_2_outlined,
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Cancel", style: TextStyle(color: Colors.grey[600])),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () async {
              try {
                await supabase
                    .from('product_master')
                    .update({
                      'name': nameController.text,
                      'description': descriptionController.text,
                      'price': double.tryParse(priceController.text) ?? 0,
                      'stock_quantity': int.tryParse(stockController.text) ?? 0,
                    })
                    .eq('product_id', product['product_id']);

                if (context.mounted) Navigator.pop(context);
                fetchProducts(); // Refresh the list
              } catch (e) {
                _showError('Error updating product: $e');
              }
            },
            child: const Text("Save"),
          ),
        ],
        // ----------------- END STYLED DIALOG -----------------
      ),
    );
  }

  /// DELETE: Deletes a product
  Future<void> deleteProduct(int productId) async {
    // Optional: Show confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this product?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text("Cancel", style: TextStyle(color: Colors.grey[600])),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await supabase
          .from('product_master')
          .delete()
          .eq('product_id', productId);
      fetchProducts(); // Refresh the list
    } catch (e) {
      _showError('Error deleting product: $e');
    }
  }

  /// Helper: Shows a snackbar error message
  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }

  // --- Helper Widget for Dialog TextFields ---
  Widget _buildDialogTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: TextStyle(color: primaryBlue),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: primaryBlue.withOpacity(0.7)),
          prefixIcon: Icon(icon, color: accentBlue),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: accentBlue, width: 2),
          ),
        ),
      ),
    );
  }

  // -----------------------------------------------------------------
  // ------------------------- UI-ENHANCED ---------------------------
  // -----------------------------------------------------------------

  // ... (all your functions and variables are the same) ...

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // We'll set a base white, just in case.
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Manage Products"),
        backgroundColor: primaryBlue, // Themed AppBar
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      // --- ⬇️ THIS IS THE FIX ⬇️ ---
      body: Container(
        // We add a Container to force the background color
        width: double.infinity,
        height: double.infinity,
        color: lightBlue.withOpacity(0.2), // Your light blue theme color
        child: loading
            ? Center(child: CircularProgressIndicator(color: accentBlue))
            : products.isEmpty
            ? Center(
                child: Text(
                  "No products found.\nAdd one to get started.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(12.0),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final product = products[index];
                  // The rest of your ListView.builder is unchanged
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
                      leading: SizedBox(
                        width: 50,
                        height: 50,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8.0),
                          child: product['image_url'] != null
                              ? Image.network(
                                  product['image_url'],
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Container(
                                        color: Colors.grey[200],
                                        child: const Icon(
                                          Icons.image_not_supported,
                                          color: Colors.grey,
                                        ),
                                      ),
                                )
                              : Container(
                                  color: primaryBlue.withOpacity(0.1),
                                  child: Icon(
                                    Icons.shopping_bag,
                                    color: primaryBlue,
                                  ),
                                ),
                        ),
                      ),
                      title: Text(
                        product['name'],
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Text(
                        "Price: ₹${product['price']} | Stock: ${product['stock_quantity']}",
                        style: TextStyle(color: Colors.grey[700]),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(Icons.edit, color: accentBlue),
                            onPressed: () => showEditDialog(product),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete,
                              color: Colors.redAccent,
                            ),
                            onPressed: () =>
                                deleteProduct(product['product_id']),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),

      // --- ⬆️ END OF FIX ⬆️ ---
      floatingActionButton: FloatingActionButton(
        backgroundColor: primaryBlue, // Themed FAB
        foregroundColor: Colors.white,
        onPressed: addProductDialog,
        child: const Icon(Icons.add),
        tooltip: 'Add Product',
      ),
    );
  }
}
