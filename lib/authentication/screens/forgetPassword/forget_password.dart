import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/authentication/screens/forgetPassword/reset_password.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class ForgetPasswordScreen extends StatelessWidget {
  const ForgetPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Padding(
        padding: const EdgeInsets.all(TSizes.defaultSpace),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            //Heading
            Text(
              "TTexts.forgetPasswordTitle",
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: TSizes.spaceBtwItems),
            Text(
              "TTexts.forgetPasswordSubTitle",
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: TSizes.spaceBtwSection),

            //TextField
            TextFormField(
              decoration: const InputDecoration(
                labelText: "TTexts.urEmail",
                prefixIcon: Icon(Icons.mail),
              ),
            ),
            const SizedBox(height: TSizes.spaceBtwSection),

            //Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ResetPasswordScreen(),
                    ),
                  );
                },
                child: const Text("TTexts.signInBtn"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
