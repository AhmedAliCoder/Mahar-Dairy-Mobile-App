import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/authentication/user/models/user_model.dart';
import 'package:mahar_dairy_farm/data/repositeries/user_repositories.dart';

class AdminUserScreen extends StatefulWidget {
  const AdminUserScreen({super.key});

  @override
  State<AdminUserScreen> createState() => _AdminUserScreenState();
}

class _AdminUserScreenState extends State<AdminUserScreen> {
  final UserRepository _users = UserRepository();
  late Future<List<UserModel>> _usersFuture;

  @override
  void initState() {
    super.initState();
    _usersFuture = _users.getAllUsers();
  }

  void _reload() {
    setState(() => _usersFuture = _users.getAllUsers());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Users'),
        actions: [
          IconButton(
            onPressed: _reload,
            tooltip: 'Refresh users',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<UserModel>>(
        future: _usersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Could not load users: ${snapshot.error}'),
                  TextButton(onPressed: _reload, child: const Text('Retry')),
                ],
              ),
            );
          }
          final users = snapshot.data ?? const <UserModel>[];
          if (users.isEmpty) {
            return const Center(child: Text('No users have registered yet.'));
          }
          return ListView.separated(
            itemCount: users.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final user = users[index];
              return ListTile(
                leading: CircleAvatar(
                  child: Text(
                    user.fullName.isEmpty
                        ? '?'
                        : user.fullName.substring(0, 1).toUpperCase(),
                  ),
                ),
                title: Text(user.fullName),
                subtitle: Text('${user.email}\n${user.phoneNumber}'),
                isThreeLine: user.phoneNumber.isNotEmpty,
                trailing: Text(
                  user.role == 'admin' ? 'Owner' : 'User',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
