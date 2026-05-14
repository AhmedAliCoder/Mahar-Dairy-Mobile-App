import 'package:flutter/material.dart';

class DrawerWidget extends StatelessWidget {
  const DrawerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        children: const [
          DrawerHeader(child: Text("Admin Panel")),
          ListTile(title: Text("Dashboard")),
          ListTile(title: Text("Users")),
          ListTile(title: Text("Animals")),
          ListTile(title: Text("Auctions")),
          ListTile(title: Text("Settings")),
        ],
      ),
    );
  }
}
