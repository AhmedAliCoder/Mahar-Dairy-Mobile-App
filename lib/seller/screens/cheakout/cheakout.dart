import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/appbar/appbar.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/container/rounded_container.dart';
import 'package:online_cattle_mandi/common/widgets/products/cart_items.dart';
import 'package:online_cattle_mandi/seller/screens/cheakout/widget/billing_address_section.dart';
import 'package:online_cattle_mandi/seller/screens/cheakout/widget/billing_amount_section.dart';
import 'package:online_cattle_mandi/seller/screens/cheakout/widget/billing_payment_section.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';
import 'package:online_cattle_mandi/utils/helpers/helper_function.dart';

class CheakoutScreen extends StatelessWidget {
  const CheakoutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    THelperFunctions.isDarkMode(context);
    return Scaffold(
      appBar: TAppBar(
        showBackArrow: true,
        title: Text(
          "Order Review",
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
      body: const SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(TSizes.defaultSpace),
          child: Column(
            children: [
              //Items in cart
              TCartItems(showAddRemoveButton: false),
              SizedBox(height: TSizes.spaceBtwSection),

              //Coupon Textfield
              //TCouponTextField(),
              SizedBox(height: TSizes.spaceBtwSection),

              //Billing Section
              TRoundedContainer(
                showBorder: false,
                backgroundColor: Colors.transparent,
                child: Column(
                  children: [
                    //Pricing
                    TBillingAmountSection(),
                    SizedBox(height: TSizes.spaceBtwItems),
                    //Divider
                    Divider(),
                    SizedBox(height: TSizes.spaceBtwItems),
                    //Payment Method
                    TBillingPaymentSection(),
                    SizedBox(height: TSizes.spaceBtwItems),
                    //Address
                    TBillingAddressSection(),
                    SizedBox(height: TSizes.spaceBtwItems),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(TSizes.defaultSpace),
        child: ElevatedButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const Placeholder()),
            );
          },
          child: const Text("Cheakout \$256.0"),
        ),
      ),
    );
  }
}
