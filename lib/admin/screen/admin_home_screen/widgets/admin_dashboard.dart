import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/common/widgets/cards/dashboard_card.dart';
import 'package:mahar_dairy_farm/data/services/api_client.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  late Future<Map<String, dynamic>> _stats;

  @override
  void initState() {
    super.initState();
    _stats = ApiClient.get('admin/stats', authenticated: true);
  }

  int _count(Map<String, dynamic> data, String group, String key) {
    final value = data[group];
    if (value is! Map<String, dynamic> || value[key] is! num) {
      throw const FormatException(
        'The server returned invalid dashboard data.',
      );
    }
    return (value[key] as num).toInt();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _stats,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Column(
            children: [
              Text(
                'Could not load dashboard: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
              TextButton(
                onPressed:
                    () => setState(
                      () =>
                          _stats = ApiClient.get(
                            'admin/stats',
                            authenticated: true,
                          ),
                    ),
                child: const Text('Retry'),
              ),
            ],
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = snapshot.data!;
        final stats = [
          (
            title: 'Users',
            number: '${_count(data, 'users', 'total')}',
            color: const Color(0xffF6625E),
            icon: Icons.people,
          ),
          (
            title: 'Animal listings',
            number: '${_count(data, 'animals', 'total')}',
            color: const Color(0xff1AA6A6),
            icon: Icons.pets,
          ),
          (
            title: 'Pending approval',
            number: '${_count(data, 'animals', 'pending')}',
            color: const Color(0xffF39C12),
            icon: Icons.hourglass_top,
          ),
          (
            title: 'Approved listings',
            number: '${_count(data, 'animals', 'approved')}',
            color: const Color(0xff4B2C4D),
            icon: Icons.check_circle_outline,
          ),
        ];

        return Column(
          children: [
            for (var index = 0; index < stats.length; index += 2) ...[
              if (index > 0) const SizedBox(height: 15),
              Row(
                children: [
                  Expanded(
                    child: DashboardCard(
                      number: stats[index].number,
                      title: stats[index].title,
                      color: stats[index].color,
                      icon: stats[index].icon,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: DashboardCard(
                      number: stats[index + 1].number,
                      title: stats[index + 1].title,
                      color: stats[index + 1].color,
                      icon: stats[index + 1].icon,
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}
