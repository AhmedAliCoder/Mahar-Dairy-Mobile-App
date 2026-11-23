import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/authentication/screens/login/login.dart';
import 'package:mahar_dairy_farm/authentication/user/providers/user_provider.dart';
import 'package:mahar_dairy_farm/data/repositeries/authentication_repositories.dart';
import 'package:mahar_dairy_farm/utils/roles.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:provider/provider.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key, required this.email});

  final String email;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _code = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    setState(() => _isLoading = true);
    try {
      await AuthenticationRepository.instance.verifyEmail(
        email: widget.email,
        code: _code.text.trim(),
      );
      if (!mounted) return;
      final user = await AuthenticationRepository.instance.getCurrentUser();
      if (!mounted) return;
      context.read<UserProvider>().setUser(user);
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => AppRoles.homeFor(user.role)),
        (_) => false,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resend() async {
    try {
      await AuthenticationRepository.instance.resendVerificationCode(
        widget.email,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('A verification code has been sent.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed:
              () => Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              ),
          icon: const Icon(Icons.close),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(TSizes.defaultSpace),
          child: Column(
            children: [
              Image.asset(
                'assets/light_logo.jfif',
                width: MediaQuery.of(context).size.width * 0.6,
              ),
              const SizedBox(height: TSizes.spaceBtwSection),
              Text(
                'Verify your email',
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: TSizes.spaceBtwItems),
              Text(
                'Enter the 6-digit code sent to ${widget.email}.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: TSizes.spaceBtwSection),
              TextField(
                controller: _code,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'Verification code',
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _verify,
                  child:
                      _isLoading
                          ? const CircularProgressIndicator()
                          : const Text('Verify email'),
                ),
              ),
              TextButton(
                onPressed: _isLoading ? null : _resend,
                child: const Text('Resend code'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
