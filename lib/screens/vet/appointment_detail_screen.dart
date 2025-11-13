import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class AppointmentDetailScreen extends StatefulWidget {
  final int appointmentId;
  const AppointmentDetailScreen({required this.appointmentId, Key? key})
    : super(key: key);

  @override
  State<AppointmentDetailScreen> createState() =>
      _AppointmentDetailScreenState();
}

class _AppointmentDetailScreenState extends State<AppointmentDetailScreen> {
  final supabase = Supabase.instance.client;
  late Future<Map<String, dynamic>> _appointmentFuture;

  // --- Using your exact colors from login_screen.dart ---
  final Color primaryBlue = const Color(0xFF0A2342);
  final Color accentBlue = const Color(0xFF1877F2);
  final Color lightBlue = const Color(0xFFE3F2FD);

  @override
  void initState() {
    super.initState();
    _appointmentFuture = _fetchAppointmentDetails();
  }

  // --- MODIFIED to use Dialogs ---
  Future<void> _launchURL(String fileUrl) async {
    final Uri uri = Uri.parse(fileUrl);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        // --- CHANGED to use Dialog ---
        _showErrorDialog('Could not open file: $fileUrl');
      }
    }
  }

  Future<Map<String, dynamic>> _fetchAppointmentDetails() async {
    try {
      final response = await supabase
          .from('appointment_transaction')
          .select(
            '*, pet_master(*, user_master(*), medical_record_transaction(*)), vet_master(city, user_master(name, phone))',
          )
          .eq('appointment_id', widget.appointmentId)
          .single();
      return response;
    } catch (e) {
      throw Exception('Failed to load appointment details: $e');
    }
  }

  // --- MODIFIED to use Dialogs ---
  Future<void> _updateAppointmentStatus(String newStatus) async {
    try {
      await supabase
          .from('appointment_transaction')
          .update({'status': newStatus})
          .eq('appointment_id', widget.appointmentId);

      if (mounted) {
        // --- CHANGED to use Dialog ---
        _showSuccessDialog('Appointment status updated to $newStatus!');
      }

      // Refresh the data
      setState(() {
        _appointmentFuture = _fetchAppointmentDetails();
      });
    } catch (e) {
      if (mounted) {
        // --- CHANGED to use Dialog ---
        _showErrorDialog('Error updating status: $e');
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
        title: const Text('Appointment Details'),
        backgroundColor: primaryBlue, // Themed AppBar
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      // --- FIX FOR BLACK BACKGROUND ---
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: lightBlue.withOpacity(0.2), // Light blue background
        child: FutureBuilder<Map<String, dynamic>>(
          future: _appointmentFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(color: accentBlue),
              );
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return _buildErrorState('Could not load details.');
            }

            final appointment = snapshot.data!;
            final pet = appointment['pet_master'] ?? {};
            final owner = pet['user_master'] ?? {};
            final vet = appointment['vet_master'] ?? {};
            final vetName = vet?['user_master']?['name'] ?? 'N/A';
            final vetPhone = vet?['user_master']?['phone'] ?? 'N/A';

            final medicalRecords = List<Map<String, dynamic>>.from(
              pet['medical_record_transaction'] ?? [],
            );

            return ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                _buildDetailCard(
                  context,
                  title: 'Appointment Info',
                  icon: Icons.calendar_today_outlined,
                  children: [
                    _buildDetailRow(
                      'Date',
                      appointment['appointment_date'] ?? 'N/A',
                    ),
                    _buildDetailRow('Time', appointment['time_slot'] ?? 'N/A'),
                    _buildDetailRow(
                      'Status',
                      (appointment['status'] ?? 'N/A').toUpperCase(),
                      isStatus: true,
                    ),
                  ],
                ),
                _buildDetailCard(
                  context,
                  title: 'Pet Details',
                  icon: Icons.pets_outlined,
                  children: [
                    _buildDetailRow('Name', pet['pet_name'] ?? 'N/A'),
                    _buildDetailRow('Breed', pet['breed'] ?? 'N/A'),
                    _buildDetailRow('Age', pet['age']?.toString() ?? 'N/A'),
                    _buildDetailRow('Gender', pet['gender'] ?? 'N/A'),
                  ],
                ),
                _buildDetailCard(
                  context,
                  title: 'Pet Parent Info',
                  icon: Icons.person_outline,
                  children: [
                    _buildDetailRow('Name', owner['name'] ?? 'N/A'),
                    _buildDetailRow('Contact', owner['phone'] ?? 'N/A'),
                    _buildDetailRow('Address', appointment['address'] ?? 'N/A'),
                  ],
                ),

                _buildDetailCard(
                  context,
                  title: 'Medical History',
                  icon: Icons.folder_copy_outlined,
                  children: [
                    if (medicalRecords.isEmpty)
                      const Text(
                        'No medical records found for this pet.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    if (medicalRecords.isNotEmpty)
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: medicalRecords.length,
                        itemBuilder: (context, index) {
                          final record = medicalRecords[index];
                          // --- STYLED LISTTILE ---
                          return ListTile(
                            leading: Icon(Icons.file_copy, color: accentBlue),
                            title: Text(
                              record['file_type']?.toUpperCase() ?? 'Record',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Uploaded: ${record['upload_date']?.substring(0, 10) ?? 'N/A'}',
                            ),
                            trailing: const Icon(
                              Icons.open_in_new,
                              color: Colors.grey,
                            ),
                            onTap: () {
                              if (record['file_url'] != null) {
                                _launchURL(record['file_url']);
                              } else {
                                _showErrorDialog('File URL not found.');
                              }
                            },
                          );
                        },
                      ),
                  ],
                ),

                const SizedBox(height: 20),
                // --- STYLED BUTTONS ---
                Wrap(
                  spacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => _updateAppointmentStatus('confirmed'),
                      child: const Text('Confirm'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => _updateAppointmentStatus('completed'),
                      child: const Text('Mark as Completed'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => _updateAppointmentStatus('cancelled'),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ],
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

  // --- UI Helper: Styled Card (Consistent with other screens) ---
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

  // --- UI Helper: Styled Text Row (Consistent with other screens) ---
  Widget _buildDetailRow(String label, String value, {bool isStatus = false}) {
    Color valueColor = Colors.black87;
    FontWeight valueWeight = FontWeight.normal;

    if (isStatus) {
      valueColor = Colors.orange;
      if (value.toLowerCase() == 'completed' ||
          value.toLowerCase() == 'confirmed') {
        valueColor = Colors.green;
      }
      if (value.toLowerCase() == 'cancelled') valueColor = Colors.red;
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
