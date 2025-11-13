import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'appointment_detail_screen.dart'; // Make sure this import is here

class VetDashboard extends StatefulWidget {
  const VetDashboard({Key? key}) : super(key: key);

  @override
  State<VetDashboard> createState() => _VetDashboardState();
}

class _VetDashboardState extends State<VetDashboard> {
  final supabase = Supabase.instance.client;
  bool _isAvailable = false;
  bool _isLoading = true;
  String? _vetId;

  // --- Using your exact colors from login_screen.dart ---
  final Color primaryBlue = const Color(0xFF0A2342);
  final Color accentBlue = const Color(0xFF1877F2);
  final Color lightBlue = const Color(0xFFE3F2FD);

  @override
  void initState() {
    super.initState();
    _getVetIdAndStatus();
  }

  // --- MODIFIED to use Dialogs ---
  Future<void> _getVetIdAndStatus() async {
    print("Attempting to fetch vet status..."); // <-- Your log
    setState(() => _isLoading = true);
    try {
      final userId = supabase.auth.currentUser!.id;
      print("Fetching for user ID: $userId"); // <-- Your log

      final vetData = await supabase
          .from('vet_master')
          .select('vet_id, availability_status')
          .eq('user_id', userId)
          .single(); // This throws error if not exactly one row found

      print("Vet data fetched successfully: $vetData"); // <-- Your log

      if (mounted) {
        // Check if widget is still mounted before calling setState
        setState(() {
          _vetId = vetData['vet_id'].toString();
          // Inside setState:
          _isAvailable =
              (vetData['availability_status']?.toString().toLowerCase() ==
              'true');
        });
      }
    } catch (e) {
      // Handle error
      print("🔴 ERROR fetching vet status: $e"); // <-- Your log
      if (mounted) {
        // --- CHANGED to use Dialog ---
        _showErrorDialog("Error loading vet data: $e");
      }
    } finally {
      print("Finished fetching, setting loading to false."); // <-- Your log
      if (mounted) {
        // Check if widget is still mounted
        setState(() => _isLoading = false);
      }
    }
  }

  // --- (Your logic function _updateAvailability is unchanged) ---
  Future<void> _updateAvailability(bool newStatus) async {
    setState(() => _isAvailable = newStatus);
    await supabase
        .from('vet_master')
        .update({'availability_status': newStatus})
        .eq('vet_id', _vetId!);
  }

  // --- (Your logic function _fetchVetAppointments is unchanged) ---
  Future<List<Map<String, dynamic>>> _fetchVetAppointments() async {
    if (_vetId == null) return [];
    final response = await supabase
        .from('appointment_transaction')
        .select('*, pet_master(pet_name, user_master(name, phone))')
        .eq('vet_id', _vetId!)
        .order('appointment_date');
    return List<Map<String, dynamic>>.from(response);
  }

  // --- Helper Function for Dialogs (NEW) ---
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

  // -----------------------------------------------------------------
  // ------------------------- UI-ENHANCED ---------------------------
  // -----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Base color
      appBar: AppBar(
        // --- STYLED APPBAR ---
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', height: 32),
            const SizedBox(width: 12),
            const Text("Vet Dashboard"),
          ],
        ),
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: "Logout",
            onPressed: () async {
              await supabase.auth.signOut();
              if (mounted) {
                Navigator.of(
                  context,
                ).pushNamedAndRemoveUntil('/login', (route) => false);
              }
            },
          ),
        ],
      ),
      // --- FIX FOR BLACK BACKGROUND ---
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: lightBlue.withOpacity(0.2), // Light blue background
        child: Column(
          children: [
            // --- STYLED 'ON DUTY' SWITCH ---
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Card(
                elevation: 3,
                shadowColor: primaryBlue.withOpacity(0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 68,
                        child: Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : SwitchListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 6,
                        ),
                        title: Text(
                          "On Duty",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: primaryBlue,
                          ),
                        ),
                        subtitle: Text(
                          _isAvailable
                              ? 'You are available for new appointments'
                              : 'You are currently off duty',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        value: _isAvailable,
                        onChanged: _updateAvailability,
                        activeColor: accentBlue,
                      ),
              ),
            ),

            // --- STYLED SECTION HEADER ---
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Icon(Icons.list_alt_outlined, color: primaryBlue),
                  const SizedBox(width: 8),
                  Text(
                    "Upcoming Appointments",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: primaryBlue,
                    ),
                  ),
                ],
              ),
            ),

            // --- STYLED APPOINTMENT LIST ---
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _fetchVetAppointments(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: CircularProgressIndicator(color: accentBlue),
                    );
                  }
                  if (snapshot.hasError) {
                    return _buildErrorState(
                      'Error fetching appointments: ${snapshot.error}',
                    );
                  }
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return _buildEmptyState();
                  }
                  final appointments = snapshot.data!;
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    itemCount: appointments.length,
                    itemBuilder: (context, index) {
                      final appt = appointments[index];
                      final petName = appt['pet_master']?['pet_name'] ?? 'N/A';
                      final ownerName =
                          appt['pet_master']?['user_master']?['name'] ?? 'N/A';
                      final status = appt['status'] ?? 'pending';

                      // --- STYLED CARD & LISTTILE ---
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
                            backgroundColor: accentBlue.withOpacity(0.1),
                            child: Icon(Icons.pets_outlined, color: accentBlue),
                          ),
                          title: Text(
                            "$petName (Owner: $ownerName)",
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            "Date: ${appt['appointment_date']} at ${appt['time_slot']}",
                            style: TextStyle(color: Colors.grey[700]),
                          ),
                          trailing: _buildStatusChip(status),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => AppointmentDetailScreen(
                                  appointmentId: appt['appointment_id'],
                                ),
                              ),
                            ).then(
                              (_) => setState(() {}),
                            ); // Refresh list on return
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Helper for Styled Empty State ---
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_busy_outlined, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No Appointments Found',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: primaryBlue,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You have no upcoming appointments.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.grey[700]),
          ),
        ],
      ),
    );
  }

  // --- Helper for Styled Error State ---
  Widget _buildErrorState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 60, color: Colors.red[300]),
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey[700]),
            ),
          ),
        ],
      ),
    );
  }

  // --- Helper widget to create a styled chip for the order status ---
  Widget _buildStatusChip(String status) {
    Color chipColor = Colors.orange;
    Color textColor = Colors.white;

    switch (status.toLowerCase()) {
      case 'completed':
        chipColor = Colors.green;
        break;
      case 'confirmed':
        chipColor = accentBlue;
        break;
      case 'cancelled':
        chipColor = Colors.red;
        break;
      case 'pending':
      default:
        chipColor = Colors.orange;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: chipColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.bold,
          fontSize: 10,
        ),
      ),
    );
  }
}
