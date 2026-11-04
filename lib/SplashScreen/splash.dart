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
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final logoSize = (constraints.maxWidth * 0.38).clamp(96.0, 150.0);
            final spinnerSize = (constraints.maxWidth * 0.2).clamp(48.0, 80.0);
            final verticalGap = (constraints.maxHeight * 0.12).clamp(
              16.0,
              80.0,
            );

            return Container(
              width: double.infinity,
              color: Colors.white,
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SpinKitPouringHourGlass(
                              color: TColors.primaryColor,
                              size: spinnerSize,
                            ),
                            SizedBox(height: verticalGap),
                            Image.asset(
                              "assets/Logo.png",
                              width: logoSize,
                              height: logoSize,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              "Welcome to Mahar Dairy Farm",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 20),
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.red),
                              ),
                              TextButton(
                                onPressed: _isRetrying ? null : _checkUserData,
                                child: const Text('Retry'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
