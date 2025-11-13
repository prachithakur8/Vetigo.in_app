import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AnalyticsDashboard extends StatefulWidget {
  const AnalyticsDashboard({Key? key}) : super(key: key);

  @override
  State<AnalyticsDashboard> createState() => _AnalyticsDashboardState();
}

class _AnalyticsDashboardState extends State<AnalyticsDashboard> {
  int _userCount = 0;
  int _appointmentCount = 0;
  int _productCount = 0;
  double _totalRevenue = 0.0;
  bool _isLoading = true;

  final Color primaryBlue = const Color(0xFF0A2342);
  final Color accentBlue = const Color(0xFF1877F2);
  final Color lightBlue = const Color(0xFFE3F2FD);

  @override
  void initState() {
    super.initState();
    _fetchAnalytics();
  }

  // --- (Your logic function _fetchAnalytics is unchanged) ---
  Future<void> _fetchAnalytics() async {
    final supabase = Supabase.instance.client;
    try {
      final userCount = await supabase
          .from('user_master')
          .count(CountOption.exact);
      final appointmentCount = await supabase
          .from('appointment_transaction')
          .count(CountOption.exact);
      final productCount = await supabase
          .from('product_master')
          .count(CountOption.exact);
      final revenueResponse = await supabase.rpc(
        'sum_total_price',
        params: {'order_status_input': 'paid'},
      );
      final totalRevenue = (revenueResponse ?? 0.0) as num;
      if (mounted) {
        setState(() {
          _userCount = userCount;
          _appointmentCount = appointmentCount;
          _productCount = productCount;
          _totalRevenue = totalRevenue.toDouble();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error fetching analytics: $e'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }
  // --- (End of logic function) ---

  // -----------------------------------------------------------------
  // ------------------------- UI-ENHANCED ---------------------------
  // -----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Set base to white
      appBar: AppBar(
        title: const Text('Dashboard Analytics'),
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      // --- ⬇️ FIX FOR BLACK BACKGROUND ⬇️ ---
      body: Container(
        // This Container forces the light blue background
        width: double.infinity,
        height: double.infinity,
        color: lightBlue.withOpacity(0.2),
        child: _isLoading
            ? Center(child: CircularProgressIndicator(color: accentBlue))
            : Padding(
                padding: const EdgeInsets.all(16.0),
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 1.1,
                  children: [
                    _buildStatCard(
                      'Total Users',
                      _userCount.toString(),
                      Icons.people_outline,
                      accentBlue,
                    ),
                    _buildStatCard(
                      'Total Revenue',
                      '₹${_totalRevenue.toStringAsFixed(2)}',
                      Icons.attach_money_outlined,
                      Colors.green.shade600,
                    ),
                    _buildStatCard(
                      'Total Appointments',
                      _appointmentCount.toString(),
                      Icons.calendar_today_outlined,
                      Colors.orange.shade700,
                    ),
                    _buildStatCard(
                      'Total Products',
                      _productCount.toString(),
                      Icons.shopping_bag_outlined,
                      Colors.purple.shade600,
                    ),
                  ],
                ),
              ),
      ),
      // --- ⬆️ END OF FIX ⬆️ ---
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color iconColor,
  ) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15.0)),
      elevation: 4,
      shadowColor: primaryBlue.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: iconColor.withOpacity(0.1),
              child: Icon(icon, size: 28, color: iconColor),
            ),
            const Spacer(),
            Text(
              value,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: primaryBlue,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                color: Colors.black54,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
