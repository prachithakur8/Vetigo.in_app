import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/auth/login_screen.dart';
import 'main_dashboard.dart';
import 'models/user_role.dart';

class RootPage extends StatefulWidget {
  const RootPage({Key? key}) : super(key: key);

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  Future<UserRole?> _checkAuthAndGetRole() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    if (user == null) {
      return null;
    }

    // User is logged in, now fetch their role from user_master table
    try {
      final response = await supabase
          .from('user_master')
          .select('user_type')
          .eq('user_id', user.id)
          .single();
      return getUserRole(response['user_type'].toString());
    } catch (e) {
      // If fetching role fails, sign out and treat as logged out
      await supabase.auth.signOut();
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserRole?>(
      future: _checkAuthAndGetRole(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData && snapshot.data != null) {
          // User is logged in and role is fetched
          return MainDashboard(role: snapshot.data!);
        }

        // User is not logged in or role could not be fetched
        return const LoginScreen();
      },
    );
  }
}
