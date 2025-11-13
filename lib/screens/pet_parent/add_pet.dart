import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../services/notification_service.dart';

class AddPetPage extends StatefulWidget {
  const AddPetPage({Key? key}) : super(key: key);

  @override
  State<AddPetPage> createState() => _AddPetPageState();
}

class _AddPetPageState extends State<AddPetPage> {
  // Supabase client
  final supabase = Supabase.instance.client;

  // Form
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _breedController = TextEditingController();
  final _ageController = TextEditingController();
  String? _gender;

  // Image
  Uint8List? _petImageBytes;
  String? _petImageName;
  bool _loading = false;

  // --- Using your exact colors from login_screen.dart ---
  final Color primaryBlue = const Color(0xFF0A2342);
  final Color accentBlue = const Color(0xFF1877F2);
  final Color lightBlue = const Color(0xFFE3F2FD);

  // --- (Your logic functions _pickImage, _submit are unchanged) ---
  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70, // Compress image
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        setState(() {
          _petImageBytes = bytes;
          _petImageName = picked.path; // Used for file extension
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error picking image: $e')));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_petImageBytes == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select an image')));
      return;
    }

    setState(() => _loading = true);

    try {
      final user = supabase.auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      // 1️⃣ Generate a unique filename for the image
      final fileExtension = _petImageName!.substring(
        _petImageName!.lastIndexOf('.'),
      );
      final fileName = '${const Uuid().v4()}$fileExtension';
      final contentType = fileExtension.toLowerCase() == '.png'
          ? 'image/png'
          : 'image/jpeg';

      // 2️⃣ Upload image to Supabase Storage
      final bucket = supabase.storage.from('pet_photos');
      await bucket.uploadBinary(
        'pets/$fileName', // Folder path within the bucket
        _petImageBytes!,
        fileOptions: FileOptions(contentType: contentType),
      );

      // 3️⃣ Get the public URL for the uploaded image
      final publicUrl = bucket.getPublicUrl('pets/$fileName');

      // 4️⃣ Insert pet details into 'pet_master' table
      await supabase.from('pet_master').insert({
        'user_id': user.id,
        'pet_name': _nameController.text.trim(),
        'breed': _breedController.text.trim(),
        'age': int.parse(_ageController.text.trim()),
        'gender': _gender,
        'pet_photo_url': publicUrl, // Save the image URL
      });
      await NotificationService().createNotification(
        message:
            "Your new pet, ${_nameController.text.trim()}, has been added!",
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pet profile saved!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context); // Go back to the previous screen
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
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
        title: const Text('Add a New Pet'),
        centerTitle: true,
        backgroundColor: primaryBlue, // Themed AppBar
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      // --- FIX FOR BLACK BACKGROUND ---
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: lightBlue.withOpacity(0.2), // Light blue background
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                // --- STYLED IMAGE PICKER ---
                GestureDetector(
                  onTap: _pickImage,
                  child: CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.white, // White background
                    backgroundImage: _petImageBytes != null
                        ? MemoryImage(_petImageBytes!)
                        : null,
                    child: _petImageBytes == null
                        ? Icon(
                            Icons.add_a_photo,
                            size: 40,
                            color: accentBlue, // Themed icon
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Tap to add a photo',
                  style: TextStyle(
                    color: primaryBlue.withOpacity(0.7),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 32),

                // --- STYLED TEXT FIELDS ---
                TextFormField(
                  controller: _nameController,
                  decoration: _buildInputDecoration(
                    label: 'Pet Name',
                    icon: Icons.pets_outlined,
                  ),
                  validator: (value) =>
                      value == null || value.isEmpty ? 'Enter pet name' : null,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _breedController,
                  decoration: _buildInputDecoration(
                    label: 'Breed',
                    icon: Icons.pets_outlined,
                  ),
                  validator: (value) =>
                      value == null || value.isEmpty ? 'Enter breed' : null,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _ageController,
                  keyboardType: TextInputType.number,
                  decoration: _buildInputDecoration(
                    label: 'Age',
                    icon: Icons.calendar_today_outlined,
                  ),
                  validator: (value) =>
                      value == null || value.isEmpty ? 'Enter age' : null,
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  value: _gender,
                  decoration: _buildInputDecoration(
                    label: 'Gender',
                    icon: Icons.wc_outlined,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Male', child: Text('Male')),
                    DropdownMenuItem(value: 'Female', child: Text('Female')),
                  ],
                  onChanged: (val) => setState(() => _gender = val),
                  validator: (value) => value == null ? 'Select gender' : null,
                ),
                const SizedBox(height: 32),

                // --- STYLED SAVE BUTTON (from login screen) ---
                Container(
                  width: double.infinity,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [primaryBlue, accentBlue]),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: accentBlue.withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _loading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: _loading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'Save Pet',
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
          ),
        ),
      ),
    );
  }

  // --- Helper function for consistent InputDecoration ---
  InputDecoration _buildInputDecoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: primaryBlue.withOpacity(0.8),
        fontWeight: FontWeight.w500,
      ),
      prefixIcon: Icon(icon, color: accentBlue),
      // Style the border
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15.0),
        borderSide: BorderSide(color: Colors.grey.shade300),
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
    );
  }
}
