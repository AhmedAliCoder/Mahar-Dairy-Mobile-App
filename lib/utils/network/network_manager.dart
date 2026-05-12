import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class NetworkManager {
  // Singleton pattern (optional, but useful)
  NetworkManager._privateConstructor();
  static final NetworkManager instance = NetworkManager._privateConstructor();

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<ConnectivityResult>? _connectionSubscription;

  final ValueNotifier<ConnectivityResult> connectionStatus = ValueNotifier(
    ConnectivityResult.none,
  );

  /// Start listening to connectivity changes
  void init() {
    _connectionSubscription =
        _connectivity.onConnectivityChanged.listen(
              _updateConnectionStatus
                  as void Function(List<ConnectivityResult> event)?,
            )
            as StreamSubscription<ConnectivityResult>?;
  }

  /// Stop listening
  void dispose() {
    _connectionSubscription?.cancel();
  }

  /// Internal update method for connection status
  void _updateConnectionStatus(ConnectivityResult result) {
    connectionStatus.value = result;

    if (result == ConnectivityResult.none) {
      // Without context, use your TLoaders with globalKey setup
      //TLoaders.warningSnackBar(title: "No Internet Connection");
    }
  }

  /// Check if device is connected to internet
  Future<bool> isConnected() async {
    try {
      final result = await _connectivity.checkConnectivity();
      return result != ConnectivityResult.none;
    } on PlatformException {
      return false;
    }
  }
}
