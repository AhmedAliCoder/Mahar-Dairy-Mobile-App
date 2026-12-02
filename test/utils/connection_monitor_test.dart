import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/utils/network/connection_monitor.dart';

void main() {
  test('distinguishes no network from an unavailable backend', () async {
    final monitor = ConnectionMonitor(
      connectivityReader: () async => const [ConnectivityResult.none],
      connectivityChanges: const Stream.empty(),
      backendHealthCheck: () async => fail('Health check must not run offline'),
    );

    await monitor.checkNow();
    expect(monitor.status, ConnectionStatus.offline);
    monitor.dispose();

    final serverDown = ConnectionMonitor(
      connectivityReader: () async => const [ConnectivityResult.wifi],
      connectivityChanges: const Stream.empty(),
      backendHealthCheck: () async => false,
    );
    await serverDown.checkNow();
    expect(serverDown.status, ConnectionStatus.serverUnavailable);
    serverDown.dispose();
  });

  test('retries pending sync work when the backend is healthy', () async {
    var healthy = false;
    var reconnectCalls = 0;
    final monitor = ConnectionMonitor(
      connectivityReader: () async => const [ConnectivityResult.wifi],
      connectivityChanges: const Stream.empty(),
      backendHealthCheck: () async => healthy,
    );
    monitor.addOnlineHandler(() async {
      reconnectCalls++;
    });

    await monitor.checkNow();
    expect(monitor.status, ConnectionStatus.serverUnavailable);
    expect(reconnectCalls, 0);

    healthy = true;
    await monitor.checkNow();
    expect(monitor.status, ConnectionStatus.online);
    expect(reconnectCalls, 1);

    monitor.setSyncStatus(status: SyncStatus.pending, pendingOperations: 1);
    await monitor.checkNow();
    expect(reconnectCalls, 2);

    monitor.setSyncStatus(status: SyncStatus.idle, pendingOperations: 0);
    await monitor.checkNow();
    expect(reconnectCalls, 2);
    monitor.dispose();
  });
}
