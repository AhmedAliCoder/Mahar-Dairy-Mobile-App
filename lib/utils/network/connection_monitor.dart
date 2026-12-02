import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mahar_dairy_farm/utils/constants/api_constants.dart';

enum ConnectionStatus { checking, online, offline, serverUnavailable }

enum SyncStatus { idle, pending, syncing, failed }

typedef ConnectivityReader = Future<List<ConnectivityResult>> Function();
typedef BackendHealthCheck = Future<bool> Function();

class ConnectionMonitor extends ChangeNotifier {
  ConnectionMonitor({
    Connectivity? connectivity,
    http.Client? client,
    ConnectivityReader? connectivityReader,
    Stream<List<ConnectivityResult>>? connectivityChanges,
    BackendHealthCheck? backendHealthCheck,
    this.onlineCheckInterval = const Duration(seconds: 30),
    this.initialRetryInterval = const Duration(seconds: 5),
    this.maximumRetryInterval = const Duration(seconds: 60),
  }) : _connectivity = connectivity ?? Connectivity(),
       _client = client ?? http.Client(),
       _ownsClient = client == null,
       _connectivityReader = connectivityReader,
       _connectivityChanges = connectivityChanges,
       _backendHealthCheck = backendHealthCheck;

  static final ConnectionMonitor instance = ConnectionMonitor();

  final Connectivity _connectivity;
  final http.Client _client;
  final bool _ownsClient;
  final ConnectivityReader? _connectivityReader;
  final Stream<List<ConnectivityResult>>? _connectivityChanges;
  final BackendHealthCheck? _backendHealthCheck;
  final Duration onlineCheckInterval;
  final Duration initialRetryInterval;
  final Duration maximumRetryInterval;

  final Set<Future<void> Function()> _onlineHandlers = {};
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _timer;
  Duration? _nextRetry;
  bool _started = false;
  bool _checking = false;
  int _pendingOperations = 0;
  SyncStatus _syncStatus = SyncStatus.idle;
  ConnectionStatus _status = ConnectionStatus.checking;

  ConnectionStatus get status => _status;
  SyncStatus get syncStatus => _syncStatus;
  int get pendingOperations => _pendingOperations;
  bool get isBackendAvailable => _status == ConnectionStatus.online;

  void start() {
    if (_started) return;
    _started = true;
    final changes = _connectivityChanges ?? _connectivity.onConnectivityChanged;
    _subscription = changes.listen((_) => unawaited(checkNow()));
    unawaited(checkNow());
  }

  void addOnlineHandler(Future<void> Function() handler) {
    _onlineHandlers.add(handler);
  }

  void removeOnlineHandler(Future<void> Function() handler) {
    _onlineHandlers.remove(handler);
  }

  void setSyncStatus({
    required SyncStatus status,
    required int pendingOperations,
  }) {
    _syncStatus = status;
    _pendingOperations = pendingOperations;
    notifyListeners();
  }

  Future<void> checkNow() async {
    if (_checking) return;
    _checking = true;
    final previousStatus = _status;
    try {
      final connectivity =
          await (_connectivityReader?.call() ??
              _connectivity.checkConnectivity());
      final hasNetwork = connectivity.any(
        (result) => result != ConnectivityResult.none,
      );
      if (!hasNetwork) {
        _status = ConnectionStatus.offline;
        _nextRetry = maximumRetryInterval;
        return;
      }
      if (previousStatus == ConnectionStatus.offline) {
        _nextRetry = initialRetryInterval;
      }

      final healthy = await (_backendHealthCheck?.call() ?? _checkBackend())
          .timeout(const Duration(seconds: 4));
      _status =
          healthy
              ? ConnectionStatus.online
              : ConnectionStatus.serverUnavailable;
      if (healthy) {
        _nextRetry = null;
        if (previousStatus != ConnectionStatus.online ||
            (_syncStatus == SyncStatus.pending && _pendingOperations > 0)) {
          await _notifyOnlineHandlers();
        }
      } else {
        _scheduleFailureBackoff();
      }
    } on TimeoutException {
      _status = ConnectionStatus.serverUnavailable;
      _scheduleFailureBackoff();
    } catch (error) {
      _status = ConnectionStatus.serverUnavailable;
      _scheduleFailureBackoff();
      if (kDebugMode) {
        debugPrint('Connection check failed: $error');
      }
    } finally {
      _checking = false;
      notifyListeners();
      _scheduleNextCheck();
    }
  }

  Future<bool> _checkBackend() async {
    final baseUrl = APIConstants.baseUrl.replaceFirst(RegExp(r'/$'), '');
    final response = await _client
        .get(Uri.parse('$baseUrl/api/health/ready'))
        .timeout(const Duration(seconds: 4));
    if (response.statusCode != 200) return false;
    final decoded = jsonDecode(response.body);
    return decoded is Map<String, dynamic> && decoded['status'] == 'ready';
  }

  Future<void> _notifyOnlineHandlers() async {
    for (final handler in _onlineHandlers.toList()) {
      try {
        await handler();
      } catch (error) {
        if (kDebugMode) {
          debugPrint('Reconnect handler failed: $error');
        }
      }
    }
  }

  void _scheduleFailureBackoff() {
    _nextRetry ??= initialRetryInterval;
  }

  void _scheduleNextCheck() {
    if (!_started) return;
    _timer?.cancel();
    final delay =
        _status == ConnectionStatus.online
            ? onlineCheckInterval
            : _nextRetry ?? initialRetryInterval;
    _timer = Timer(delay, () => unawaited(checkNow()));
    if (_status != ConnectionStatus.online && delay < maximumRetryInterval) {
      _nextRetry = Duration(
        seconds:
            (delay.inSeconds * 2)
                .clamp(
                  initialRetryInterval.inSeconds,
                  maximumRetryInterval.inSeconds,
                )
                .toInt(),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_subscription?.cancel());
    if (_ownsClient) _client.close();
    super.dispose();
  }
}
