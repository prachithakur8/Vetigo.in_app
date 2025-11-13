import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// Note: You may need 'image_picker' if you add photo editing later
// import 'dart:typed_data';
// import 'package:image_picker/image_picker.dart';

class PetDetailScreen extends StatefulWidget {
  final String petId; // This is correct (String)
  const PetDetailScreen({required this.petId, Key? key}) : super(key: key);

  @override
  State<PetDetailScreen> createState() => _PetDetailScreenState();
}

class _PetDetailScreenState extends State<PetDetailScreen> {
  final supabase = Supabase.instance.client;
  late Future<Map<String, dynamic>> _petFuture;

  final _nameController = TextEditingController();
  final _breedController = TextEditingController();
  final _ageController = TextEditingController();
  bool _isEditing = false;

  // --- Using your exact colors from login_screen.dart ---
  final Color primaryBlue = const Color(0xFF0A2342);
  final Color accentBlue = const Color(0xFF1877F2);
  final Color lightBlue = const Color(0xFFE3F2FD);

  @override
  void initState() {
    super.initState();
    _petFuture = _fetchPetDetails();
  }

  Future<Map<String, dynamic>> _fetchPetDetails() async {
    final response = await supabase
        .from('pet_master')
        .select()
        .eq('pet_id', widget.petId)
        .single();
    // Pre-fill controllers
    _nameController.text = response['pet_name'] ?? '';
    _breedController.text = response['breed'] ?? '';
    _ageController.text = response['age']?.toString() ?? '';
    return response;
  }

  // --- MODIFIED to use Dialogs ---
  Future<void> _updatePetDetails() async {
    try {
      await supabase
          .from('pet_master')
          .update({
            'pet_name': _nameController.text.trim(),
            'breed': _breedController.text.trim(),
            'age': int.parse(_ageController.text.trim()),
          })
          .eq('pet_id', widget.petId);

      if (!mounted) return;
      // --- CHANGED to use Dialog ---
      _showSuccessDialog('Pet details updated!');

      setState(() {
        _isEditing = false;
        _petFuture = _fetchPetDetails(); // Refresh data
      });
    } catch (e) {
      if (!mounted) return;
      // --- CHANGED to use Dialog ---
      _showErrorDialog('Error updating: $e');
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
        title: Text('Success!', style: TextStyle(color: primaryBlue)),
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
        title: Text(_isEditing ? 'Edit Pet Profile' : 'Pet Profile'),
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: _isEditing ? 'Cancel Edit' : 'Edit Pet',
            icon: Icon(_isEditing ? Icons.close : Icons.edit_outlined),
            onPressed: () => setState(() => _isEditing = !_isEditing),
          ),
        ],
      ),
      // --- FIX FOR BLACK BACKGROUND ---
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: lightBlue.withOpacity(0.2), // Light blue background
        child: FutureBuilder<Map<String, dynamic>>(
          future: _petFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(color: accentBlue),
              );
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return _buildErrorState('Could not load pet details.');
            }
            final pet = snapshot.data!;

            // We use SingleChildScrollView to prevent overflow
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: _isEditing ? _buildEditForm(pet) : _buildDetailView(pet),
            );
          },
        ),
      ),
    );
  }

  // --- Helper for Styled Error/Empty State ---
  Widget _buildErrorState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 60, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Load Failed',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: primaryBlue,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.grey[700]),
          ),
        ],
      ),
    );
  }

  /// --- UI Helper: Styled Detail View ---
  Widget _buildDetailView(Map<String, dynamic> pet) {
    return Column(
      children: [
        Center(
          child: CircleAvatar(
            radius: 60,
            backgroundColor: primaryBlue.withOpacity(0.1),
            backgroundImage: (pet['pet_photo_url'] != null)
                ? NetworkImage(pet['pet_photo_url'])
                : null,
            child: (pet['pet_photo_url'] == null)
                ? Icon(Icons.pets, size: 50, color: accentBlue)
                : null,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          pet['pet_name'] ?? 'N/A',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: primaryBlue,
          ),
        ),
        const SizedBox(height: 24),
        _buildDetailCard(
          context,
          title: 'Pet Info',
          icon: Icons.info_outline,
          children: [
            _buildDetailRow('Breed', pet['breed'] ?? 'N/A'),
            _buildDetailRow('Age', pet['age']?.toString() ?? 'N/A'),
            _buildDetailRow('Gender', pet['gender'] ?? 'N/A'),
          ],
        ),
        // You can add more cards here for medical records, etc.
      ],
    );
  }

  /// --- UI Helper: Styled Edit Form ---
  Widget _buildEditForm(Map<String, dynamic> pet) {
    return Column(
      children: [
        Center(
          child: CircleAvatar(
            radius: 60,
            backgroundColor: primaryBlue.withOpacity(0.1),
            backgroundImage: (pet['pet_photo_url'] != null)
                ? NetworkImage(pet['pet_photo_url'])
                : null,
            child: (pet['pet_photo_url'] == null)
                ? Icon(Icons.pets, size: 50, color: accentBlue)
                : null,
          ),
        ),
        const SizedBox(height: 32),
        _buildStyledTextField(
          controller: _nameController,
          label: 'Pet Name',
          icon: Icons.pets_outlined,
        ),
        _buildStyledTextField(
          controller: _breedController,
          label: 'Breed',
          icon: Icons.pets_outlined,
        ),
        _buildStyledTextField(
          controller: _ageController,
          label: 'Age',
          icon: Icons.calendar_today_outlined,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [primaryBlue, accentBlue]),
            borderRadius: BorderRadius.circular(20),
          ),
          child: ElevatedButton(
            onPressed: _updatePetDetails,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: const Text(
              'Save Changes',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// --- UI Helper: Re-used from Admin screens ---
  Widget _buildStyledTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool enabled = true,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: primaryBlue.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        enabled: enabled,
        style: TextStyle(
          color: primaryBlue,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: primaryBlue.withOpacity(0.8),
            fontWeight: FontWeight.w500,
          ),
          prefixIcon: Icon(icon, color: accentBlue),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15.0),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15.0),
            borderSide: BorderSide(color: accentBlue, width: 2),
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
        ),
      ),
    );
  }

  /// --- UI Helper: Re-used from Admin screens ---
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

  /// --- UI Helper: Re-used from Admin screens ---
  Widget _buildDetailRow(String label, String value) {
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
              style: const TextStyle(fontSize: 16, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}
