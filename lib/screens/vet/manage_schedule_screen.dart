import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ManageScheduleScreen extends StatefulWidget {
  const ManageScheduleScreen({Key? key}) : super(key: key);

  @override
  State<ManageScheduleScreen> createState() => _ManageScheduleScreenState();
}

class _ManageScheduleScreenState extends State<ManageScheduleScreen> {
  bool _isAvailable = true;
  // In a real app, this would be a more complex data structure
  // representing hours for each day of the week.

  // --- Using your exact colors from login_screen.dart ---
  final Color primaryBlue = const Color(0xFF0A2342);
  final Color accentBlue = const Color(0xFF1877F2);
  final Color lightBlue = const Color(0xFFE3F2FD);

  @override
  void initState() {
    // TODO: Fetch the vet's current availability status from vet_master
    super.initState();
  }

  // --- MODIFIED to use Dialogs ---
  void _saveSchedule() {
    // TODO: Implement Supabase call to update the vet's availability
    // in the 'vet_master' table (e.g., a JSONB column for hours).

    // --- CHANGED to use Dialog ---
    _showSuccessDialog('Schedule updated successfully!');
  }

  // --- Helper Function for Dialog (NEW) ---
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
        title: const Text('Manage My Schedule'),
        backgroundColor: primaryBlue, // Themed AppBar
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      // --- FIX FOR BLACK BACKGROUND ---
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: lightBlue.withOpacity(0.2), // Light blue background
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // --- STYLED AVAILABILITY CARD ---
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15.0),
              ),
              elevation: 3,
              shadowColor: primaryBlue.withOpacity(0.1),
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15.0),
                ),
                title: Text(
                  'Available for new appointments',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: primaryBlue,
                  ),
                ),
                value: _isAvailable,
                onChanged: (value) {
                  setState(() {
                    _isAvailable = value;
                  });
                },
                activeColor: accentBlue,
              ),
            ),
            const SizedBox(height: 24),

            // --- STYLED WORKING HOURS CARD ---
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15.0),
              ),
              elevation: 3,
              shadowColor: primaryBlue.withOpacity(0.1),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Set Working Hours (Placeholder)',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: primaryBlue,
                      ),
                    ),
                    const Divider(height: 24, thickness: 1),
                    _buildScheduleRow('Monday', '9:00 AM - 5:00 PM'),
                    _buildScheduleRow('Tuesday', '9:00 AM - 5:00 PM'),
                    _buildScheduleRow(
                      'Wednesday',
                      'Not Available',
                      isOff: true,
                    ),
                    _buildScheduleRow('Thursday', '9:00 AM - 5:00 PM'),
                    _buildScheduleRow('Friday', '9:00 AM - 3:00 PM'),
                    _buildScheduleRow('Saturday', 'Not Available', isOff: true),
                    _buildScheduleRow('Sunday', 'Not Available', isOff: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            // --- STYLED SAVE BUTTON (from login page) ---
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
                onPressed: _saveSchedule,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: const Text(
                  'Save Schedule',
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
    );
  }

  // --- Helper widget for styling schedule rows ---
  Widget _buildScheduleRow(String day, String time, {bool isOff = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            day,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          Text(
            time,
            style: TextStyle(
              fontSize: 16,
              color: isOff ? Colors.redAccent : Colors.green.shade700,
              fontWeight: isOff ? FontWeight.normal : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
