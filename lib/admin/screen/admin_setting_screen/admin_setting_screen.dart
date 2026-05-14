import 'package:flutter/material.dart';

class AdminSettingScreen extends StatefulWidget {
  const AdminSettingScreen({super.key});

  @override
  State<AdminSettingScreen> createState() => _AdminSettingScreenState();
}

class _AdminSettingScreenState extends State<AdminSettingScreen> {
  bool isDark = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const CircleAvatar(radius: 40),
          const SizedBox(height: 10),
          const Text("Admin Name"),

          const SizedBox(height: 20),

          SwitchListTile(
            title: const Text("Dark Mode"),
            value: isDark,
            onChanged: (val) {
              setState(() => isDark = val);
            },
          ),

          TextField(
            decoration: const InputDecoration(labelText: "New Password"),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: () {},
            child: const Text("Change Password"),
          ),
        ],
      ),
    );
  }
}
