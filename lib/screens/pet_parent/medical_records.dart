import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/notification_service.dart';

class MedicalRecordsScreen extends StatefulWidget {
  const MedicalRecordsScreen({Key? key}) : super(key: key);

  @override
  State<MedicalRecordsScreen> createState() => _MedicalRecordsScreenState();
}

class _MedicalRecordsScreenState extends State<MedicalRecordsScreen> {
  final supabase = Supabase.instance.client;

  // --- Using your exact colors from login_screen.dart ---
  final Color primaryBlue = const Color(0xFF0A2342);
  final Color accentBlue = const Color(0xFF1877F2);
  final Color lightBlue = const Color(0xFFE3F2FD);

  // --- (Your logic functions _launchURL, _fetchUserPets, _fetchRecords are unchanged) ---
  Future<void> _launchURL(String fileUrl) async {
    final Uri uri = Uri.parse(fileUrl);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        // --- CHANGED to use Dialog ---
        _showErrorDialog('Could not open file: $fileUrl');
      }
    }
  }

  Future<List<Map<String, dynamic>>> _fetchUserPets() async {
    final userId = supabase.auth.currentUser!.id;
    final response = await supabase
        .from('pet_master')
        .select('pet_id, pet_name')
        .eq('user_id', userId);
    return List<Map<String, dynamic>>.from(response);
  }

  Future<List<Map<String, dynamic>>> _fetchRecords() async {
    final userId = supabase.auth.currentUser!.id;
    final petResponse = await supabase
        .from('pet_master')
        .select('pet_id')
        .eq('user_id', userId);
    final petIds = petResponse.map((p) => p['pet_id']).toList();
    if (petIds.isEmpty) {
      return [];
    }
    final response = await supabase
        .from('medical_record_transaction')
        .select('*, pet_master(pet_name), vet_master(user_master(name))')
        .inFilter('pet_id', petIds) // Using inFilter as in your code
        .order('upload_date', ascending: false);
    return List<Map<String, dynamic>>.from(response);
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

  // --- STYLED Dialog to select a pet ---
  Future<String?> _showPetSelectionDialog() async {
    final pets = await _fetchUserPets();
    if (pets.isEmpty) {
      if (mounted) {
        // --- CHANGED to use Dialog ---
        _showErrorDialog('Please add a pet first before uploading records.');
      }
      return null;
    }

    String? selectedPetId;
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Text('Select Pet', style: TextStyle(color: primaryBlue)),
          content: DropdownButtonFormField<String>(
            hint: const Text('Choose a pet...'),
            value: selectedPetId,
            isExpanded: true,
            decoration: _buildInputDecoration(
              label: 'Pet',
              icon: Icons.pets_outlined,
            ),
            items: pets.map((pet) {
              return DropdownMenuItem<String>(
                value: pet['pet_id'] as String, // This is a String (uuid)
                child: Text(pet['pet_name']),
              );
            }).toList(),
            onChanged: (value) {
              selectedPetId = value;
              Navigator.of(context).pop(); // Close dialog on selection
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Cancel', style: TextStyle(color: Colors.grey[600])),
            ),
          ],
        );
      },
    );
    return selectedPetId;
  }

  // --- MODIFIED _uploadRecord to use Dialogs ---
  Future<void> _uploadRecord() async {
    final petId = await _showPetSelectionDialog();
    if (petId == null) {
      return; // User either has no pets or cancelled
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'png'],
    );

    if (result != null) {
      final file = File(result.files.single.path!);
      final fileExtension = result.files.single.extension ?? 'bin';
      final fileName = '${const Uuid().v4()}.$fileExtension';
      final filePath = 'medical-records/$fileName';

      try {
        await supabase.storage
            .from('medical_records_bucket')
            .upload(filePath, file);

        final fileUrl = supabase.storage
            .from('medical_records_bucket')
            .getPublicUrl(filePath);

        await supabase.from('medical_record_transaction').insert({
          'pet_id': petId,
          'vet_id': null,
          'file_type': fileExtension.toUpperCase(),
          'file_url': fileUrl,
          'upload_date': DateTime.now().toIso8601String(),
        });
        await NotificationService().createNotification(
          message: "A new $fileExtension record was added for your pet.",
        );

        setState(() {}); // Refresh the list
        if (mounted) {
          // --- CHANGED to use Dialog ---
          _showSuccessDialog('Record added successfully!');
        }
      } catch (e) {
        if (mounted) {
          // --- CHANGED to use Dialog ---
          _showErrorDialog('Error adding record: $e');
        }
      }
    }
  }

  // -----------------------------------------------------------------
  // ------------------------- UI-ENHANCED ---------------------------
  // -----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Base color
      appBar: AppBar(
        title: const Text("Medical Records"),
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
          future: _fetchRecords(),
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

            final records = snapshot.data!;
            return RefreshIndicator(
              onRefresh: () async {
                setState(() {}); // Re-run the _fetchRecords future
              },
              child: ListView.builder(
                padding: const EdgeInsets.all(12.0),
                itemCount: records.length,
                itemBuilder: (context, index) {
                  final record = records[index];
                  final petName = record['pet_master']?['pet_name'] ?? 'N/A';

                  // --- STYLED CARD ---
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
                          Icons.file_copy_outlined,
                          color: primaryBlue,
                        ),
                      ),
                      title: Text(
                        "${record['file_type'].toUpperCase()} for $petName",
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        "Uploaded on: ${record['upload_date'].substring(0, 10)}",
                      ),
                      trailing: Icon(
                        Icons.open_in_new,
                        color: accentBlue.withOpacity(0.7),
                      ),
                      onTap: () {
                        if (record['file_url'] != null) {
                          _launchURL(record['file_url']);
                        } else {
                          _showErrorDialog('File URL not found.');
                        }
                      },
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        onPressed: _uploadRecord,
        tooltip: 'Upload Record',
        child: const Icon(Icons.upload_file),
      ),
    );
  }

  // --- Helper for consistent form field styling ---
  InputDecoration _buildInputDecoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: label,
      hintStyle: TextStyle(
        color: primaryBlue.withOpacity(0.6),
        fontWeight: FontWeight.w500,
      ),
      prefixIcon: Icon(icon, color: accentBlue),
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
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
    );
  }

  // --- Helper for Styled Empty State ---
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.folder_off_outlined, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No Medical Records',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: primaryBlue,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Upload a record to get started.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.grey[700]),
          ),
        ],
      ),
    );
  }
}
