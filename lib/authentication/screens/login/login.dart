import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/authentication/screens/login/login_controller.dart';
import 'package:mahar_dairy_farm/authentication/screens/forgetPassword/forget_password.dart';
import 'package:mahar_dairy_farm/authentication/screens/signup/signup.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late LoginController controller;

  @override
  void initState() {
    super.initState();
    controller = LoginController();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = THelperFunctions.isDarkMode(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(TSizes.defaultSpace),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  const SizedBox(height: 40),

                  const CircleAvatar(
                    radius: 64,
                    backgroundImage: AssetImage("assets/Logo.png"),
                  ),

                  const SizedBox(height: 20),

                  Text(
                    "Login",
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),

                  const SizedBox(height: TSizes.sm),

                  Text(
                    "Stay connected with your farm anytime",
                    style: Theme.of(context).textTheme.labelLarge,
                  ),

                  const SizedBox(height: 30),

                  /// EMAIL
                  TextField(
                    controller: controller.email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.email),
                      label: Text(kDebugMode ? 'Email or username' : 'Email'),
                      helperText:
                          kDebugMode
                              ? 'Development: admin/123 (Admin) or user/123 (User)'
                              : null,
                    ),
                  ),

                  const SizedBox(height: 10),

                  /// PASSWORD
                  TextField(
                    controller: controller.password,
                    obscureText: controller.obscurePassword,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.lock),
                      label: const Text("Password"),
                      suffixIcon: IconButton(
                        icon: Icon(
                          controller.obscurePassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() {
                            controller.togglePasswordVisibility();
                          });
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  /// REMEMBER + FORGOT
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: TSizes.sm,
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            value: controller.rememberMe,
                            onChanged: (value) {
                              setState(() {
                                controller.toggleRemember(value);
                              });
                            },
                          ),
                          const Text("Remember Me"),
                        ],
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder:
                                  (context) => const ForgetPasswordScreen(),
                            ),
                          );
                        },
                        child: Text(
                          "Forgot Password",
                          style: TextStyle(
                            color: dark ? TColors.white : TColors.primaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  /// LOGIN BUTTON
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed:
                          controller.isLoading
                              ? null
                              : () async {
                                setState(() => controller.isLoading = true);
                                await controller.login(context);
                                if (mounted) setState(() {});
                              },
                      child:
                          controller.isLoading
                              ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                              : const Text("Sign In"),
                    ),
                  ),

                  const SizedBox(height: 15),

                  /// SIGNUP
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SignUpScreen(),
                          ),
                        );
                      },
                      child: const Text("Create New Account"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
