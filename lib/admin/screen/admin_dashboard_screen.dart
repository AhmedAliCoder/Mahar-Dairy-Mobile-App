// lib/admin/screens/admin_dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({Key? key}) : super(key: key);

  @override
  _AdminDashboardScreenState createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  Map<String, dynamic>? stats;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchStats();
  }

  Future<void> fetchStats() async {
    try {
      // Ensure you pass your Admin JWT token in the headers
      final response = await http.get(
        Uri.parse('http://YOUR_NODE_SERVER_IP:3000/api/admin/stats'),
        headers: {'Authorization': 'Bearer YOUR_ADMIN_TOKEN'},
      );

      if (response.statusCode == 200) {
        setState(() {
          stats = json.decode(response.body);
          isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching stats: $e');
      setState(() => isLoading = false);
    }
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Owner Dashboard')),
      body:
          isLoading
              ? const Center(child: CircularProgressIndicator())
              : stats == null
              ? const Center(child: Text('Failed to load stats.'))
              : RefreshIndicator(
                onRefresh: fetchStats,
                child: GridView.count(
                  padding: const EdgeInsets.all(16),
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  children: [
                    _buildStatCard(
                      'Total GMV',
                      'Rs. ${stats!['market']['gmv']}',
                      Icons.monetization_on,
                      Colors.green,
                    ),
                    _buildStatCard(
                      'Est. Commission',
                      'Rs. ${stats!['market']['estimatedCommission']}',
                      Icons.account_balance_wallet,
                      Colors.blue,
                    ),
                    _buildStatCard(
                      'Pending Animals',
                      '${stats!['animals']['pending_approval'] ?? 0}',
                      Icons.pets,
                      Colors.orange,
                    ),
                    _buildStatCard(
                      'Active Sellers',
                      '${stats!['users']['seller'] ?? 0}',
                      Icons.storefront,
                      Colors.purple,
                    ),
                    _buildStatCard(
                      'Open Complaints',
                      '${stats!['complaints']['open'] ?? 0}',
                      Icons.warning_amber_rounded,
                      Colors.red,
                    ),
                    _buildStatCard(
                      'Completed Orders',
                      '${stats!['orders']['completed']?['count'] ?? 0}',
                      Icons.check_circle_outline,
                      Colors.teal,
                    ),
                  ],
                ),
              ),
    );
  }
}
