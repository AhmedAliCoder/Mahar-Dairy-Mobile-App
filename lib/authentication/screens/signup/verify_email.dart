import 'package:flutter/material.dart';
<<<<<<< HEAD

=======
import 'package:mahar_dairy_farm/admin/admin_navigation_menu.dart';
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
import 'package:mahar_dairy_farm/authentication/screens/login/login.dart';
import 'package:mahar_dairy_farm/data/repositeries/authentication_repositories.dart';
import 'package:mahar_dairy_farm/user/user_navigation_menu.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      final preferences = await SharedPreferences.getInstance();
      if (!mounted) return;
      final role = preferences.getString('role') ?? 'user';
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder:
              (_) =>
                  role == 'admin'
                      ? const AdminNavigationMenu()
                      : const UserNavigationMenu(),
        ),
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
<<<<<<< HEAD
    final dark = THelperFunctions.isDarkMode(context);

    const lightLogo = "assets/Logo.png";
    const darkLogo = "assets/Logo.png";

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.pushReplacement(
=======
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed:
              () => Navigator.pushAndRemoveUntil(
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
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
<<<<<<< HEAD
              /// Logo
              Image(
                image: AssetImage(dark ? darkLogo : lightLogo),
=======
              Image.asset(
                'assets/Logo.png',
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
                width: MediaQuery.of(context).size.width * 0.6,
              ),
              const SizedBox(height: TSizes.spaceBtwSection),
<<<<<<< HEAD

              /// Title
=======
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
              Text(
                'Verify your email',
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: TSizes.spaceBtwItems),
<<<<<<< HEAD

              /// Message
              Text(
                "Your account has been created successfully.",
                style: Theme.of(context).textTheme.labelLarge,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: TSizes.spaceBtwItems),

              Text(
                "Please check your email and verify your account before continuing.",
                style: Theme.of(context).textTheme.labelMedium,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: TSizes.spaceBtwSection),

              /// Continue Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SuccessfullyEmailScreen(),
                      ),
                    );
                  },
                  child: const Text("Continue"),
                ),
              ),

              const SizedBox(height: TSizes.spaceBtwItems),

              /// Resend Button
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          "Email verification service will be connected with the backend.",
                        ),
                      ),
                    );
                  },
                  child: const Text("Resend Email"),
                ),
=======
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
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
              ),
            ],
          ),
        ),
      ),
    );
  }
}
