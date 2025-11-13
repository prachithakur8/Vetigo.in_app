import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PetAppointmentDetailScreen extends StatefulWidget {
  final int appointmentId;
  const PetAppointmentDetailScreen({required this.appointmentId, Key? key})
    : super(key: key);

  @override
  State<PetAppointmentDetailScreen> createState() =>
      _PetAppointmentDetailScreenState();
}

class _PetAppointmentDetailScreenState
    extends State<PetAppointmentDetailScreen> {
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

  Future<Map<String, dynamic>> _fetchAppointmentDetails() async {
    try {
      // Fetch the appointment and join with pet and vet tables
      final response = await supabase
          .from('appointment_transaction')
          .select(
            '*, pet_master(pet_name, breed), vet_master(city, user_master(name, phone))',
          )
          .eq('appointment_id', widget.appointmentId)
          .single();
      return response;
    } catch (e) {
      // Rethrow to be caught by FutureBuilder
      throw Exception('Failed to load appointment details: $e');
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
            if (snapshot.hasError) {
              return _buildErrorState('Error: ${snapshot.error}');
            }
            if (!snapshot.hasData) {
              return _buildErrorState('Appointment not found.');
            }

            // Data is ready, extract it
            final appt = snapshot.data!;
            final vetName =
                appt['vet_master']?['user_master']?['name'] ?? 'N/A';
            final vetPhone =
                appt['vet_master']?['user_master']?['phone'] ?? 'N/A';
            final vetCity = appt['vet_master']?['city'] ?? 'N/A';
            final petName = appt['pet_master']?['pet_name'] ?? 'N/A';
            final petBreed = appt['pet_master']?['breed'] ?? 'N/A';

            return ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                _buildDetailCard(
                  context,
                  title: 'Vet Details',
                  icon: Icons.medical_services_outlined,
                  children: [
                    _buildDetailRow('Name', vetName),
                    _buildDetailRow('City', vetCity),
                    _buildDetailRow('Contact', vetPhone),
                  ],
                ),
                _buildDetailCard(
                  context,
                  title: 'Pet Details',
                  icon: Icons.pets_outlined,
                  children: [
                    _buildDetailRow('Name', petName),
                    _buildDetailRow('Breed', petBreed),
                  ],
                ),
                _buildDetailCard(
                  context,
                  title: 'Appointment Info',
                  icon: Icons.calendar_today_outlined,
                  children: [
                    _buildDetailRow('Date', appt['appointment_date'] ?? 'N/A'),
                    _buildDetailRow('Time', appt['time_slot'] ?? 'N/A'),
                    _buildDetailRow('Address', appt['address'] ?? 'N/A'),
                    _buildDetailRow(
                      'Status',
                      (appt['status'] ?? 'N/A').toUpperCase(),
                      isStatus: true,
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

  // --- Helper widget for styling cards (Consistent with Admin UI) ---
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

  // --- Helper widget for styling text rows (Consistent with Admin UI) ---
  Widget _buildDetailRow(String label, String value, {bool isStatus = false}) {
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
