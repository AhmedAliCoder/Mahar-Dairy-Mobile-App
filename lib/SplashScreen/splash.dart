import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:mahar_dairy_farm/data/repositeries/authentication_repositories.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _redirectTimer;
  String? _error;
  bool _isRetrying = false;

  @override
  void initState() {
    super.initState();
    _redirectTimer = Timer(
      const Duration(seconds: 1),
      () => unawaited(_checkUserData()),
    );
  }

  @override
  void dispose() {
    _redirectTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkUserData() async {
    if (!mounted) return;
    setState(() {
      _error = null;
      _isRetrying = true;
    });
    try {
      await AuthenticationRepository.instance.screenRedirect(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _isRetrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: Colors.white,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SpinKitPouringHourGlass(color: TColors.primaryColor, size: 80),
            const SizedBox(height: 150),
            Center(
              child: Image.asset(
                "assets/light_logo.jfif",
                width: 150,
                height: 150,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              "Welcome to Mahar Dairy Farm",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            if (_error != null) ...[
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
              TextButton(
                onPressed: _isRetrying ? null : _checkUserData,
                child: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
