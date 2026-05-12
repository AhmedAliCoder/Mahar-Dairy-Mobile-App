import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/authentication/screens/login/login.dart';
import 'package:mahar_dairy_farm/authentication/screens/login/succesfully_email.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';

class VerifyEmailScreen extends StatelessWidget {
  const VerifyEmailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = THelperFunctions.isDarkMode(context);
    var lightLogo = "assets/Logo.png";
    var darkLogo = "assets/Logo.png";
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
              );
            },
            icon: const Icon(CupertinoIcons.clear),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(TSizes.defaultSpace),
          child: Column(
            children: [
              // Image
              Image(
                image: AssetImage(dark ? darkLogo : lightLogo),
                width: MediaQuery.of(context).size.width * 0.6,
              ),

              const SizedBox(height: TSizes.spaceBtwSection),

              // Title
              Text(
                "Confirm Your Email",
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: TSizes.spaceBtwItems),

              Text(
                "support@CodingWithAli.com",
                style: Theme.of(context).textTheme.labelLarge,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: TSizes.spaceBtwItems),

              Text(
                "TTexts.confirmEmailSubTitle",
                style: Theme.of(context).textTheme.labelMedium,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: TSizes.spaceBtwSection),

              // Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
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

              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () {},
                  child: const Text("Recend Email"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
