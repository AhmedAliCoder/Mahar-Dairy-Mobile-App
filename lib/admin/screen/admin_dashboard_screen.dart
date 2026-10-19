import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/screen/admin_home_screen/widgets/admin_dashboard.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Owner Dashboard')),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: AdminDashboard(),
      ),
    );
  }
}
