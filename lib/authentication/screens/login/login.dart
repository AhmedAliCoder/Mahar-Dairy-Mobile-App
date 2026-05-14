import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/authentication/screens/forgetPassword/forget_password.dart';
import 'package:mahar_dairy_farm/authentication/screens/signup/signup.dart';
import 'package:mahar_dairy_farm/buyer/buyer_navigation_menu.dart';
import 'package:mahar_dairy_farm/common/styles/spacing_styles.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool rememberMeClick = false;
  bool obscurePassword = true;

  @override
  Widget build(BuildContext context) {
    final dark = THelperFunctions.isDarkMode(context);
    const lightLogo = "assets/Logo.png";
    const darkLogo = "assets/Logo.png";

    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: TSpacingStyle.paddingWithAppBarHeight,
          child: Column(
            children: [
              // Logo, Title & SubTitle
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 70,
                    backgroundImage: AssetImage(dark ? darkLogo : lightLogo),
                  ),
                  Text(
                    "Login",
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: TSizes.sm),
                  Text(
                    "Stay connected with your farm anytime,",
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ],
              ),

              // Form
              Form(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: TSizes.spaceBtwItems,
                  ),
                  child: Column(
                    children: [
                      // Email
                      const TextField(
                        decoration: InputDecoration(
                          prefixIcon: Icon(Icons.mail),
                          label: Text("Your Email"),
                        ),
                      ),
                      const SizedBox(height: TSizes.spaceBtwInputField / 2),

                      // Password
                      TextField(
                        obscureText: obscurePassword,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.lock),
                          label: const Text("Your Password"),

                          // eye button
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscurePassword
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                            onPressed: () {
                              setState(() {
                                obscurePassword = !obscurePassword;
                              });
                            },
                          ),
                        ),
                      ),

                      const SizedBox(height: TSizes.spaceBtwInputField / 4),

                      // Remember Me & Forget Password
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Remember Me
                          Row(
                            children: [
                              Checkbox(
                                value: rememberMeClick,
                                onChanged: (value) {
                                  setState(() {
                                    rememberMeClick = value!;
                                  });
                                },
                              ),
                              const Text("Remember Me"),
                            ],
                          ),
                          // Forget Password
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
                                color:
                                    THelperFunctions.isDarkMode(context)
                                        ? TColors.white
                                        : TColors.primaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: TSizes.spaceBtwItems),

                      // Sign In Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () async {
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setBool('isLoggedIn', true);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) => const BuyerNavigationMenu(),
                              ),
                            );
                          },
                          child: const Text("Sign In"),
                        ),
                      ),

                      const SizedBox(height: TSizes.spaceBtwItems),

                      // Create Account Button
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

              /*// Divider
              const TFormDivider(dividerText: "or SignIn with"),
              const SizedBox(height: TSizes.spaceBtwItems),

              // Footer - Apple & Google
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: TColors.grey),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: IconButton(
                      onPressed: () {},
                      icon: const Image(
                        width: TSizes.iconMd,
                        height: TSizes.iconMd,
                        image: AssetImage("assets/logos/Apple.png"),
                      ),
                    ),
                  ),
                  const SizedBox(width: TSizes.spaceBtwItems),
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: TColors.grey),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: IconButton(
                      onPressed: () {},
                      icon: const Image(
                        width: TSizes.iconMd,
                        height: TSizes.iconMd,
                        image: AssetImage("assets/logos/google.png"),
                      ),
                    ),
                  ),
                ],
              ),*/
            ],
          ),
        ),
      ),
    );
  }
}
