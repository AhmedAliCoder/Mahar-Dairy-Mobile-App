import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/network/connection_monitor.dart';
import 'package:provider/provider.dart';

class ConnectionStatusBanner extends StatelessWidget {
  const ConnectionStatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final monitor = context.watch<ConnectionMonitor>();
    final (label, color, icon) = switch (monitor.syncStatus) {
      SyncStatus.syncing => (
        'Syncing pending changes',
        TColors.primaryColor,
        Icons.sync,
      ),
      SyncStatus.pending => (
        '${monitor.pendingOperations} '
            'change${monitor.pendingOperations == 1 ? '' : 's'} pending sync',
        TColors.warning,
        Icons.cloud_upload_outlined,
      ),
      SyncStatus.failed => (
        'Some changes could not sync',
        TColors.error,
        Icons.sync_problem,
      ),
      SyncStatus.idle => switch (monitor.status) {
        ConnectionStatus.checking => (
          'Checking server connection',
          TColors.darkGrey,
          Icons.sync,
        ),
        ConnectionStatus.online => (
          'Online',
          TColors.primaryColor,
          Icons.cloud_done_outlined,
        ),
        ConnectionStatus.offline => (
          'Offline — showing saved information',
          TColors.warning,
          Icons.cloud_off_outlined,
        ),
        ConnectionStatus.serverUnavailable => (
          'Server unavailable — showing saved information',
          TColors.error,
          Icons.cloud_off_outlined,
        ),
      },
    };

    return Material(
      color: color,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 28,
          width: double.infinity,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
