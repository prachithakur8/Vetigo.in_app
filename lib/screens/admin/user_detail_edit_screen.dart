import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserDetailEditScreen extends StatefulWidget {
  final String userId;
  const UserDetailEditScreen({required this.userId, Key? key})
    : super(key: key);

  @override
  State<UserDetailEditScreen> createState() => _UserDetailEditScreenState();
}

class _UserDetailEditScreenState extends State<UserDetailEditScreen> {
  // ... (State variables are unchanged) ...
  final supabase = Supabase.instance.client;
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  String? _userType;
  late Future<Map<String, dynamic>> _userFuture;

  final Color primaryBlue = const Color(0xFF0A2342);
  final Color accentBlue = const Color(0xFF1877F2);
  final Color lightBlue = const Color(0xFFE3F2FD);

  @override
  void initState() {
    super.initState();
    _userFuture = _fetchUserDetails();
  }

  // --- (Your logic functions _fetchUserDetails, _updateUser are unchanged) ---
  Future<Map<String, dynamic>> _fetchUserDetails() async {
    final data = await supabase
        .from('user_master')
        .select()
        .eq('user_id', widget.userId)
        .single();
    _nameController.text = data['name'];
    _phoneController.text = data['phone'];
    _userType = data['user_type'];
    return data;
  }

  Future<void> _updateUser() async {
    try {
      await supabase
          .from('user_master')
          .update({
            'name': _nameController.text.trim(),
            'phone': _phoneController.text.trim(),
            'user_type': _userType,
          })
          .eq('user_id', widget.userId);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('User updated!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating user: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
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
        title: const Text('Edit User Profile'),
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      // --- ⬇️ FIX FOR BLACK BACKGROUND ⬇️ ---
      body: Container(
        // Forcing the light blue background
        width: double.infinity,
        height: double.infinity,
        color: lightBlue.withOpacity(0.2),
        child: FutureBuilder<Map<String, dynamic>>(
          future: _userFuture,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return Center(
                child: CircularProgressIndicator(color: accentBlue),
              );
            }

            final userEmail = snapshot.data?['email'] ?? 'No email';

            // Wrapped in SingleChildScrollView to prevent keyboard overflow
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  _buildStyledTextField(
                    controller: _nameController,
                    label: 'Full Name',
                    icon: Icons.person_outline,
                  ),
                  _buildStyledTextField(
                    controller: _phoneController,
                    label: 'Phone Number',
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                  ),
                  _buildStyledTextField(
                    controller: TextEditingController(text: userEmail),
                    label: 'Email Address',
                    icon: Icons.email_outlined,
                    enabled: false,
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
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
                    child: DropdownButtonFormField<String>(
                      value: _userType,
                      items: const [
                        DropdownMenuItem(
                          value: 'PetParent',
                          child: Text('Pet Parent'),
                        ),
                        DropdownMenuItem(value: 'Vet', child: Text('Vet')),
                        DropdownMenuItem(value: 'Admin', child: Text('Admin')),
                      ],
                      onChanged: (val) => setState(() => _userType = val),
                      decoration: InputDecoration(
                        labelText: 'User Role',
                        labelStyle: TextStyle(
                          color: primaryBlue.withOpacity(0.8),
                          fontWeight: FontWeight.w500,
                        ),
                        prefixIcon: Icon(
                          Icons.verified_user_outlined,
                          color: accentBlue,
                        ),
                        border: InputBorder.none,
                      ),
                      style: TextStyle(
                        color: primaryBlue,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Container(
                    width: double.infinity,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [primaryBlue, accentBlue],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: ElevatedButton(
                      onPressed: _updateUser,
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
              ),
            );
          },
        ),
      ),
      // --- ⬆️ END OF FIX ⬆️ ---
    );
  }

  // --- (Your _buildStyledTextField helper function is unchanged) ---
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
        color: enabled ? Colors.white : Colors.grey[200],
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
          color: enabled ? primaryBlue : Colors.black54,
          fontSize: 16,
          fontWeight: FontWeight.w500, // Bolder text
        ),
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: primaryBlue.withOpacity(0.8), // Darker label
            fontWeight: FontWeight.w500,
          ),
          prefixIcon: Icon(icon, color: enabled ? accentBlue : Colors.grey),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: enabled ? lightBlue.withOpacity(0.1) : Colors.transparent,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
        ),
      ),
    );
  }
}
