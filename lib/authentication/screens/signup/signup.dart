import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/authentication/screens/signup/signup_controller.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';
import 'package:mahar_dairy_farm/utils/validators/validation.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  late SignUpController controller;

  @override
  void initState() {
    super.initState();
    controller = SignUpController();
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
      appBar: AppBar(),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(TSizes.defaultSpace),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                "Sign Up",
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: TSizes.spaceBtwSection * 2),

              /// ================= FORM =================
              Form(
                key: controller.signUpFormKey,
                child: Column(
                  children: [
                    /// First & Last Name
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: controller.firstName,
                            validator:
                                (value) => TValidator.validateEmptyText(
                                  "First Name",
                                  value,
                                ),
                            decoration: const InputDecoration(
                              labelText: "First Name",
                              prefixIcon: Icon(Icons.person),
                            ),
                          ),
                        ),
                        const SizedBox(width: TSizes.spaceBtwInputField),
                        Expanded(
                          child: TextFormField(
                            controller: controller.lastName,
                            validator:
                                (value) => TValidator.validateEmptyText(
                                  "Last Name",
                                  value,
                                ),
                            decoration: const InputDecoration(
                              labelText: "Last Name",
                              prefixIcon: Icon(Icons.person),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: TSizes.spaceBtwInputField),

                    /// Username
                    TextFormField(
                      controller: controller.username,
                      validator:
                          (value) =>
                              TValidator.validateEmptyText("Username", value),
                      decoration: const InputDecoration(
                        labelText: "User Name",
                        prefixIcon: Icon(Icons.person),
                      ),
                    ),

                    const SizedBox(height: TSizes.spaceBtwInputField),

                    /// Email
                    TextFormField(
                      controller: controller.email,
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) => TValidator.validateEmail(value!),
                      decoration: const InputDecoration(
                        labelText: "Email",
                        prefixIcon: Icon(Icons.email),
                      ),
                    ),

                    const SizedBox(height: TSizes.spaceBtwInputField),

                    /// Phone
                    TextFormField(
                      controller: controller.phone,
                      keyboardType: TextInputType.phone,
                      validator:
                          (value) => TValidator.validatePhoneNumber(value),
                      decoration: const InputDecoration(
                        labelText: "Phone No",
                        prefixIcon: Icon(Icons.phone),
                      ),
                    ),

                    const SizedBox(height: TSizes.spaceBtwInputField),

                    /// Password
                    TextFormField(
                      controller: controller.password,
                      obscureText: controller.obscurePassword,
                      validator: (value) => TValidator.validatePassword(value),
                      decoration: InputDecoration(
                        labelText: "Password",
                        prefixIcon: const Icon(Icons.lock),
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

                    const SizedBox(height: TSizes.spaceBtwInputField),

                    /// Terms & Conditions
                    Row(
                      children: [
                        Checkbox(
                          value: controller.isChecked,
                          onChanged: (value) {
                            setState(() {
                              controller.toggleCheckbox(value);
                            });
                          },
                        ),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: "I agree to",
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                TextSpan(
                                  text: "Privacy Policy",
                                  style: Theme.of(
                                    context,
                                  ).textTheme.bodyMedium?.apply(
                                    color:
                                        dark
                                            ? TColors.white
                                            : TColors.primaryColor,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                                TextSpan(
                                  text: "and",
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                TextSpan(
                                  text: "terms of use",
                                  style: Theme.of(
                                    context,
                                  ).textTheme.bodyMedium?.apply(
                                    color:
                                        dark
                                            ? TColors.white
                                            : TColors.primaryColor,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: TSizes.spaceBtwItems),

                    /// Sign Up Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          // First, check checkbox & form validation
                          if (!controller.validateForm()) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                backgroundColor: Colors.deepOrange,
                                content: Text(
                                  'Fill the all fields and Accept Terms',
                                ),
                              ),
                            );
                            return;
                          }

                          // Call the signup function (shows loader & handles network)
                          controller.signup(context);
                        },
                        child: const Text("Create New Account"),
                      ),
                    ),
                  ],
                ),
              ),

              /*              const SizedBox(height: TSizes.spaceBtwItems),

              const TFormDivider(dividerText: "or SignUp with"),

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
