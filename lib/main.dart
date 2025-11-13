import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/pet_parent/add_pet.dart';
import 'screens/pet_parent/book_appointment.dart';
import 'screens/pet_parent/medical_records.dart';
import 'screens/pet_parent/settings_screen.dart';
import 'screens/pet_parent/shop_products.dart';
import 'screens/admin/manage_products.dart';
import 'screens/pet_parent/cart_screen.dart';
import 'screens/pet_parent/profile_screen.dart';
import 'screens/pet_parent/notifications_screen.dart';
import 'root_page.dart';
import 'package:new_vetigo/screens/auth/forget_password_screen.dart';
import 'package:new_vetigo/screens/pet_parent/order_history_screen.dart';
import 'package:new_vetigo/screens/admin/analytics_dashboard.dart';
import 'package:new_vetigo/screens/admin/order_management_screen.dart';
import 'package:new_vetigo/screens/pet_parent/checkout_screen.dart';
import 'package:new_vetigo/screens/pet_parent/payment_screen.dart'; // 👈 Add this line // Handles initial auth check

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Connect to your Supabase project
  await Supabase.initialize(
    url: 'https://iudvklqxpggtwlfmhtki.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Iml1ZHZrbHF4cGdndHdsZm1odGtpIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQxMDE5OTEsImV4cCI6MjA2OTY3Nzk5MX0.8M98tj3CLeskjHDybwTM7-NPAN6y55Xy3s3AE2HsCso',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vetigo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: const Color(0xFF1E3A8A), // Calm Blue
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E3A8A)),
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        // Core
        '/': (context) => const RootPage(),
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignupScreen(),
        '/forgot_password': (context) => const ForgotPasswordScreen(),

        // Pet Parent
        '/add_pet': (context) => const AddPetPage(),
        '/book_appointment': (context) => const BookAppointmentScreen(),
        '/medical_records': (context) => const MedicalRecordsScreen(),
        '/shop_products': (context) => const ShopProductsScreen(),
        '/cart': (context) => const CartScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/settings': (context) => const SettingsScreen(),
        '/notifications': (context) => const NotificationsScreen(),
        '/order_history': (context) => const OrderHistoryScreen(),
        '/checkout': (context) => const CheckoutScreen(totalPrice: 0),
        '/payment': (context) =>
            const PaymentScreen(totalPrice: 0, shippingDetails: {}),

        // Admin
        '/manage_products': (context) => const ManageProductsScreen(),
        '/analytics': (context) => const AnalyticsDashboard(),
        '/manage_orders': (context) => const OrderManagementScreen(),
      },
    );
  }
}
