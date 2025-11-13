import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'pet_detail_screen.dart';
import 'pet_appointment_detail_screen.dart'; // 👈 Add this line

class PetParentDashboard extends StatefulWidget {
  const PetParentDashboard({Key? key}) : super(key: key);

  @override
  State<PetParentDashboard> createState() => _PetParentDashboardState();
}

class _PetParentDashboardState extends State<PetParentDashboard> {
  final supabase = Supabase.instance.client;
  late final String _userId;
  int _unreadNotifCount = 0;

  // --- Using your exact colors from login_screen.dart ---
  final Color primaryBlue = const Color(0xFF0A2342);
  final Color accentBlue = const Color(0xFF1877F2);
  final Color lightBlue = const Color(0xFFE3F2FD);

  @override
  void initState() {
    super.initState();
    _userId = supabase.auth.currentUser?.id ?? '';
    _fetchUnreadCount();
  }

  // --- (Your logic functions _fetchMyPets, _fetchUnreadCount, _fetchMyAppointments, _logout are unchanged) ---
  Future<List<Map<String, dynamic>>> _fetchMyPets() async {
    if (_userId.isEmpty) return [];
    final response = await supabase
        .from('pet_master')
        .select()
        .eq('user_id', _userId)
        .order('pet_name');
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> _fetchUnreadCount() async {
    if (_userId.isEmpty) return;
    try {
      final count = await supabase
          .from('notification_transaction')
          .count(CountOption.exact)
          .eq('user_id', _userId)
          .eq('is_read', false);

      if (mounted) {
        setState(() {
          _unreadNotifCount = count;
        });
      }
    } catch (e) {
      print('Error fetching notification count: $e');
    }
  }

  Future<List<Map<String, dynamic>>> _fetchMyAppointments() async {
    if (_userId.isEmpty) return [];
    final petResponse = await supabase
        .from('pet_master')
        .select('pet_id')
        .eq('user_id', _userId);

    final petIds = petResponse.map((p) => p['pet_id']).toList();
    if (petIds.isEmpty) return [];

    final response = await supabase
        .from('appointment_transaction')
        .select('*, vet_master(user_master(name)), pet_master(pet_name)')
        .inFilter('pet_id', petIds)
        .order('appointment_date');
    return List<Map<String, dynamic>>.from(response);
  }

  void _logout() async {
    await supabase.auth.signOut();
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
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
        // --- STYLED APPBAR ---
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', height: 32),
            const SizedBox(width: 12),
            const Text("My Dashboard"),
          ],
        ),
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      // --- FIX FOR BLACK BACKGROUND ---
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: lightBlue.withOpacity(0.2), // Light blue background
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- STYLED QUICK ACTIONS ---
              _buildQuickActionsRow(context),
              const SizedBox(height: 24),

              // --- STYLED "MY PETS" SECTION ---
              _buildSectionHeader(context, "My Pets", () {
                Navigator.pushNamed(
                  context,
                  '/add_pet',
                ).then((_) => setState(() {}));
              }),
              const SizedBox(height: 12),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _fetchMyPets(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: CircularProgressIndicator(color: accentBlue),
                    );
                  }
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return _buildEmptyStateCard(
                      "No pets added yet.",
                      "Tap the '+' to add your first pet.",
                    );
                  }
                  // --- STYLED HORIZONTAL LIST ---
                  return SizedBox(
                    height: 120, // Give horizontal list a fixed height
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: snapshot.data!.length,
                      itemBuilder: (context, index) {
                        final pet = snapshot.data![index];
                        return _buildPetCard(pet); // New styled pet card
                      },
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),

              // --- STYLED "MY APPOINTMENTS" SECTION ---
              _buildSectionHeader(context, "Upcoming Appointments", null),
              const SizedBox(height: 12),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _fetchMyAppointments(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: CircularProgressIndicator(color: accentBlue),
                    );
                  }
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return _buildEmptyStateCard(
                      "No appointments found.",
                      "Book an appointment using the quick actions.",
                    );
                  }
                  // --- STYLED VERTICAL LIST ---
                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: snapshot.data!.length,
                    itemBuilder: (context, index) {
                      final appt = snapshot.data![index];
                      final vetName =
                          appt['vet_master']?['user_master']?['name'] ?? 'N/A';
                      final petName = appt['pet_master']?['pet_name'] ?? 'N/A';
                      // New styled appointment card
                      return _buildAppointmentCard(appt, vetName, petName);
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
      // --- STYLED BOTTOM NAVIGATION BAR ---
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: primaryBlue,
        unselectedItemColor: Colors.grey[600],
        showUnselectedLabels: true,
        elevation: 8.0,
        onTap: (index) {
          switch (index) {
            case 0:
              break; // Home
            case 1:
              Navigator.pushNamed(
                context,
                '/notifications',
              ).then((_) => _fetchUnreadCount());
              break;
            case 2:
              Navigator.pushNamed(context, '/profile');
              break;
            case 3:
              _logout();
              break;
          }
        },
        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
            icon: Badge(
              label: Text(_unreadNotifCount.toString()),
              isLabelVisible: _unreadNotifCount > 0,
              child: const Icon(Icons.notifications_outlined),
            ),
            label: 'Updates',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.logout),
            label: 'Logout',
          ),
        ],
      ),
    );
  }

  // --- NEW helper for the quick action buttons ---
  Widget _buildQuickActionsRow(BuildContext context) {
    // This row contains the 5 quick action buttons
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _quickActionButton(
          context,
          Icons.add_circle_outline,
          "Add Pet",
          '/add_pet',
        ),
        _quickActionButton(
          context,
          Icons.calendar_today_outlined,
          "Book",
          '/book_appointment',
        ),
        _quickActionButton(
          context,
          Icons.receipt_long_outlined,
          "Records",
          '/medical_records',
        ),
        _quickActionButton(
          context,
          Icons.shopping_bag_outlined,
          "Shop",
          '/shop_products',
        ),
        _quickActionButton(
          context,
          Icons.list_alt_outlined,
          "My Orders",
          '/order_history',
        ),
      ],
    );
  }

  // --- UPDATED style for the action buttons ---
  Widget _quickActionButton(
    BuildContext context,
    IconData icon,
    String label,
    String route,
  ) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, route).then(
        (_) => setState(() {
          // Refresh both counts just in case
          _fetchUnreadCount();
          _fetchMyPets();
          _fetchMyAppointments();
        }),
      ),
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Material(
            elevation: 3.0, // Apply elevation to the Material
            shadowColor: primaryBlue.withOpacity(0.1),
            shape: const CircleBorder(), // Match the CircleAvatar shape
            child: CircleAvatar(
              radius: 26,
              backgroundColor: Colors.white,
              // We removed elevation from here
              child: Icon(icon, color: accentBlue, size: 26),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              color: primaryBlue.withOpacity(0.9),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // --- UPDATED style for section headers ---
  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    VoidCallback? onAdd,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: primaryBlue,
          ),
        ),
        if (onAdd != null)
          IconButton(
            icon: Icon(Icons.add_circle_outline, color: accentBlue, size: 28),
            onPressed: onAdd,
          ),
      ],
    );
  }

  // --- NEW helper for styled pet cards (horizontal list) ---
  Widget _buildPetCard(Map<String, dynamic> pet) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                PetDetailScreen(petId: pet['pet_id'] as String),
          ),
        ).then((_) => setState(() {}));
      },
      child: Container(
        width: 150, // Fixed width for horizontal items
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15.0),
          boxShadow: [
            BoxShadow(
              color: primaryBlue.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: lightBlue,
                backgroundImage: (pet['pet_photo_url'] != null)
                    ? NetworkImage(pet['pet_photo_url'])
                    : null,
                child: (pet['pet_photo_url'] == null)
                    ? Icon(Icons.pets, size: 28, color: accentBlue)
                    : null,
              ),
              const Spacer(),
              Text(
                pet['pet_name'],
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: primaryBlue,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                pet['breed'],
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- NEW helper for styled appointment cards (vertical list) ---
  Widget _buildAppointmentCard(
    Map<String, dynamic> appt,
    String vetName,
    String petName,
  ) {
    final status = appt['status'] ?? 'pending';
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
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
          child: Icon(Icons.event_available_outlined, color: accentBlue),
        ),
        title: Text(
          "Vet: $vetName for $petName",
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          "On: ${appt['appointment_date']}",
          style: TextStyle(color: Colors.grey[700]),
        ),
        trailing: Text(
          status.toUpperCase(),
          style: TextStyle(
            color: _getStatusColor(status),
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PetAppointmentDetailScreen(
                appointmentId: appt['appointment_id'],
              ),
            ),
          );
        },
      ),
    );
  }

  // --- NEW helper for empty states ---
  Widget _buildEmptyStateCard(String title, String subtitle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15.0),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: primaryBlue,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  // --- NEW helper for status color ---
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'shipped':
      case 'completed':
      case 'paid':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      case 'pending':
      default:
        return Colors.orange;
    }
  }
}
