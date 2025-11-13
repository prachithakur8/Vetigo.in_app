import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../../services/notification_service.dart';

class BookAppointmentScreen extends StatefulWidget {
  const BookAppointmentScreen({Key? key}) : super(key: key);

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  final supabase = Supabase.instance.client;

  // Pet and Vet lists
  List<Map<String, dynamic>> pets = [];
  String? selectedPetId;

  List<Map<String, dynamic>> vets = [];
  String? selectedVetId;

  // Appointment fields
  DateTime? selectedDate;
  TimeOfDay? selectedTime;
  final TextEditingController addressController = TextEditingController();

  bool isLoadingPets = true;
  bool isLoadingVets = true;

  // --- Using your exact colors from login_screen.dart ---
  final Color primaryBlue = const Color(0xFF0A2342);
  final Color accentBlue = const Color(0xFF1877F2);
  final Color lightBlue = const Color(0xFFE3F2FD);

  @override
  void initState() {
    super.initState();
    _fetchPets();
    _fetchVets();
  }

  // --- (Your logic functions _fetchPets, _fetchVets, _pickDate, _pickTime are unchanged) ---
  Future<void> _fetchPets() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      if (!mounted) return;
      setState(() {
        isLoadingPets = false;
        pets = [];
      });
      return;
    }

    try {
      final response = await supabase
          .from('pet_master')
          .select('pet_id, pet_name')
          .eq('user_id', userId);

      if (!mounted) return;
      setState(() {
        pets = List<Map<String, dynamic>>.from(response as List);
        isLoadingPets = false;
      });
    } catch (e) {
      debugPrint("Error fetching pets: $e");
      if (!mounted) return;
      setState(() {
        pets = [];
        isLoadingPets = false;
      });
    }
  }

  Future<void> _fetchVets() async {
    try {
      // Fetches vets and joins with user_master to get their names
      final response = await supabase
          .from('vet_master')
          .select('vet_id, city, user_master(name)')
          .eq('availability_status', true); // Only show available vets

      List<Map<String, dynamic>> vetList = [];

      for (var vet in response) {
        vetList.add({
          'vet_id': vet['vet_id'].toString(),
          'name': vet['user_master']?['name'] ?? 'Unknown Vet',
          'city': vet['city'],
        });
      }

      if (mounted) {
        setState(() {
          vets = vetList;
          isLoadingVets = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoadingVets = false);
      debugPrint("Error fetching vets: $e");
    }
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      initialDate: today,
    );
    if (date != null) setState(() => selectedDate = date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time != null) setState(() => selectedTime = time);
  }
  // --- (End of logic functions) ---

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
      barrierDismissible: false,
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
            onPressed: () {
              Navigator.of(ctx).pop(); // Close dialog
              Navigator.of(context).pop(); // Go back from appointment screen
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // --- Submit function MODIFIED to use dialogs ---
  Future<void> _submit() async {
    if (selectedPetId == null ||
        selectedVetId == null ||
        selectedDate == null ||
        selectedTime == null ||
        addressController.text.isEmpty) {
      // --- CHANGED ---
      _showErrorDialog('Please fill in all fields to book an appointment.');
      return;
    }

    print("--- DEBUGGING APPOINTMENT ---");
    print("LOGGED IN USER ID: ${supabase.auth.currentUser!.id}");
    print("SELECTED PET ID: $selectedPetId");
    print("SELECTED VET ID: $selectedVetId");

    final appointmentDate = DateFormat('yyyy-MM-dd').format(selectedDate!);
    final timeSlot = selectedTime!.format(context);

    try {
      await supabase.from('appointment_transaction').insert({
        'pet_id': selectedPetId, // Send the string ID directly
        'vet_id': selectedVetId,
        'appointment_date': appointmentDate,
        'time_slot': timeSlot,
        'address': addressController.text,
        'status': 'pending', // Default status
      });
      await NotificationService().createNotification(
        message:
            "Your appointment for $appointmentDate at $timeSlot is pending.",
      );

      // --- CHANGED ---
      _showSuccessDialog('Your appointment has been booked successfully!');
      // Navigator.pop(context) is now handled inside the dialog
    } catch (e) {
      // --- CHANGED ---
      _showErrorDialog('Error booking appointment: $e');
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
        title: const Text("Book Appointment"),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Pet dropdown ---
              Text(
                "Select Your Pet",
                style: TextStyle(
                  color: primaryBlue,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),
              isLoadingPets
                  ? Center(child: CircularProgressIndicator(color: accentBlue))
                  : pets.isEmpty
                  ? Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: const Text(
                        "You haven’t added any pets yet. Please add a pet first.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.red),
                      ),
                    )
                  : DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: selectedPetId,
                      items: pets
                          .map(
                            (pet) => DropdownMenuItem<String>(
                              value: pet['pet_id'].toString(),
                              child: Text(pet['pet_name']),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedPetId = value;
                        });
                      },
                      decoration: _buildInputDecoration(
                        label: "Choose a pet",
                        icon: Icons.pets_outlined,
                      ),
                    ),

              const SizedBox(height: 24),

              // --- Vet dropdown ---
              Text(
                "Select Vet",
                style: TextStyle(
                  color: primaryBlue,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),
              isLoadingVets
                  ? Center(child: CircularProgressIndicator(color: accentBlue))
                  : DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: selectedVetId,
                      items: vets
                          .map(
                            (vet) => DropdownMenuItem<String>(
                              value: vet['vet_id'],
                              child: Text("${vet['name']} (${vet['city']})"),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setState(() => selectedVetId = value),
                      decoration: _buildInputDecoration(
                        label: "Choose a vet",
                        icon: Icons.medical_services_outlined,
                      ),
                    ),
              const SizedBox(height: 24),

              // --- Address ---
              Text(
                "Your Address",
                style: TextStyle(
                  color: primaryBlue,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: addressController,
                decoration: _buildInputDecoration(
                  label: "Enter address for home visit",
                  icon: Icons.home_outlined,
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 24),

              // --- Date & Time Pickers ---
              Row(
                children: [
                  // --- Date Picker ---
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Select Date",
                          style: TextStyle(
                            color: primaryBlue,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: _pickDate,
                          child: _buildPickerContainer(
                            text: selectedDate == null
                                ? "Choose date"
                                : DateFormat.yMMMd().format(selectedDate!),
                            icon: Icons.calendar_today_outlined,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  // --- Time Picker ---
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Select Time",
                          style: TextStyle(
                            color: primaryBlue,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: _pickTime,
                          child: _buildPickerContainer(
                            text: selectedTime == null
                                ? "Choose time"
                                : selectedTime!.format(context),
                            icon: Icons.access_time_outlined,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),

              // --- Submit Button (Styled) ---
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
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: _submit,
                  child: const Text(
                    "Confirm Appointment",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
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

  // --- Helper for Date/Time picker boxes ---
  Widget _buildPickerContainer({required String text, required IconData icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15.0),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Icon(icon, color: accentBlue, size: 20),
          const SizedBox(width: 12),
          Text(
            text,
            style: TextStyle(
              color: primaryBlue,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
