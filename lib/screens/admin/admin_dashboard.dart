import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'user_detail_edit_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({Key? key}) : super(key: key);
  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final supabase = Supabase.instance.client;

  // --- Theme Colors ---
  final Color primaryBlue = const Color(0xFF0A2342);
  final Color accentBlue = const Color(0xFF1877F2);
  final Color lightBlue = const Color(0xFFE3F2FD);

  // --- (Your logic functions _fetchUsers, _deleteUser are unchanged) ---
  Future<List<Map<String, dynamic>>> _fetchUsers(String userType) async {
    final response = await supabase
        .from('user_master')
        .select()
        .eq('user_type', userType)
        .order('name');
    print('Fetched users for $userType: $response');
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> _deleteUser(String userId) async {
    final confirm =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Confirm Deletion'),
            content: const Text('Are you sure?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text(
                  'Delete',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (confirm) {
      await supabase.from('user_master').delete().eq('user_id', userId);
      setState(() {}); // Refresh list
    }
  }
  // --- (End of logic functions) ---

  // -----------------------------------------------------------------
  // ------------------------- UI-ENHANCED ---------------------------
  // -----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: lightBlue.withOpacity(0.2), // Light bg color
        appBar: AppBar(
          title: Row(
            children: [
              Image.asset('assets/images/logo.png', height: 32),
              const SizedBox(width: 12),
              const Text("Admin Panel"),
            ],
          ),
          backgroundColor: primaryBlue,
          foregroundColor: Colors.white,
          elevation: 4.0,
          actions: [
            // --- MOVED ALL ICONS EXCEPT LOGOUT ---
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: "Logout",
              onPressed: () async {
                await supabase.auth.signOut();
                if (mounted) {
                  Navigator.pushReplacementNamed(context, '/login');
                }
              },
            ),
          ],
        ),
        // --- BODY IS NOW A COLUMN ---
        body: Column(
          children: [
            // --- 1. NEW ADMIN MENU (as requested) ---
            _buildAdminMenu(),

            // --- 2. TAB BAR (Moved from AppBar) ---
            Container(
              color: primaryBlue, // Match AppBar color
              child: TabBar(
                indicatorColor: accentBlue,
                indicatorWeight: 3.0,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                tabs: const [
                  Tab(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.pets_outlined),
                        SizedBox(width: 8),
                        Text("Pet Parents"),
                      ],
                    ),
                  ),
                  Tab(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.medical_services_outlined),
                        SizedBox(width: 8),
                        Text("Vets"),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // --- 3. TAB BAR VIEW (fills remaining space) ---
            Expanded(
              child: Container(
                // This ensures the list background is light blue
                color: lightBlue.withOpacity(0.2),
                child: TabBarView(
                  children: [
                    _buildUserList("PetParent", accentBlue),
                    _buildUserList("Vet", accentBlue),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- NEW HELPER WIDGET for the admin menu ---
  Widget _buildAdminMenu() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      color: Colors.white, // Clean white background for the menu
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildAdminActionCard(
            "Analytics",
            Icons.analytics_outlined,
            accentBlue,
            () => Navigator.pushNamed(context, '/analytics'),
          ),
          _buildAdminActionCard(
            "Manage Orders",
            Icons.receipt_long_outlined,
            accentBlue,
            () => Navigator.pushNamed(context, '/manage_orders'),
          ),
          _buildAdminActionCard(
            "Manage Products",
            Icons.settings_outlined,
            accentBlue,
            () => Navigator.pushNamed(context, '/manage_products'),
          ),
        ],
      ),
    );
  }

  // --- NEW HELPER WIDGET for the menu buttons ---
  Widget _buildAdminActionCard(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: color.withOpacity(0.1),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                color: primaryBlue,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- This function is styled and unchanged ---
  Widget _buildUserList(String userType, Color iconColor) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _fetchUsers(userType),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: iconColor));
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error loading users: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(child: Text("No ${userType}s found."));
        }

        final users = snapshot.data!;

        return ListView.builder(
          padding: const EdgeInsets.all(12.0),
          itemCount: users.length,
          itemBuilder: (context, index) {
            final user = users[index];
            final userName = user['name'] ?? 'No Name Found';
            final userEmail = user['email'] ?? 'No Email';

            return Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.0),
              ),
              elevation: 3,
              margin: const EdgeInsets.symmetric(vertical: 6.0),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: iconColor.withOpacity(0.1),
                  child: Icon(
                    userType == 'PetParent'
                        ? Icons.person_outline
                        : Icons.medical_services_outlined,
                    color: iconColor,
                  ),
                ),
                title: Text(
                  userName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                subtitle: Text(
                  userEmail,
                  style: TextStyle(color: Colors.grey[600]),
                ),
                trailing: IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                  ),
                  onPressed: () => _deleteUser(user['user_id']),
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          UserDetailEditScreen(userId: user['user_id']),
                    ),
                  ).then((_) => setState(() {}));
                },
              ),
            );
          },
        );
      },
    );
  }
}
