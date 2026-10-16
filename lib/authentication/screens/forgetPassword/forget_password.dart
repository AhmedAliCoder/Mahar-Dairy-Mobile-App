import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/authentication/screens/forgetPassword/reset_password.dart';
import 'package:mahar_dairy_farm/data/repositeries/authentication_repositories.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class ForgetPasswordScreen extends StatefulWidget {
  const ForgetPasswordScreen({super.key});

  @override
  State<ForgetPasswordScreen> createState() => _ForgetPasswordScreenState();
}

class _ForgetPasswordScreenState extends State<ForgetPasswordScreen> {
  final _email = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    setState(() => _isLoading = true);
    try {
      final email = _email.text.trim();
      await AuthenticationRepository.instance.sendPasswordResetCode(email);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ResetPasswordScreen(email: email)),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Padding(
        padding: const EdgeInsets.all(TSizes.defaultSpace),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Text(
<<<<<<< HEAD
              "Forgot password",
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: TSizes.spaceBtwItems),
            Text(
              "Enter your email and we will send reset instructions.",
              style: Theme.of(context).textTheme.labelMedium,
            ),
=======
              'Reset your password',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: TSizes.spaceBtwItems),
            const Text('We will send a password reset code to your email.'),
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
            const SizedBox(height: TSizes.spaceBtwSection),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
<<<<<<< HEAD
                labelText: "Email",
=======
                labelText: 'Email',
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
                prefixIcon: Icon(Icons.mail),
              ),
            ),
            const SizedBox(height: TSizes.spaceBtwSection),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
<<<<<<< HEAD
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ResetPasswordScreen(),
                    ),
                  );
                },
                child: const Text("Submit"),
=======
                onPressed: _isLoading ? null : _sendCode,
                child:
                    _isLoading
                        ? const CircularProgressIndicator()
                        : const Text('Send reset code'),
>>>>>>> 3deabbe7e499a73dfd75cc4cda1821ade79bdd48
              ),
            ),
          ],
        ),
      ),
    );
  }
}
