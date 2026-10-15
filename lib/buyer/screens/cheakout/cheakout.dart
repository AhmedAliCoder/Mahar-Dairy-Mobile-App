import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/buyer/screens/cheakout/widget/billing_address_section.dart';
import 'package:mahar_dairy_farm/buyer/screens/cheakout/widget/billing_amount_section.dart';
import 'package:mahar_dairy_farm/buyer/screens/cheakout/widget/billing_payment_section.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/container/rounded_container.dart';
import 'package:mahar_dairy_farm/common/widgets/products/cart_items.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';

class CheakoutScreen extends StatelessWidget {
  const CheakoutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    THelperFunctions.isDarkMode(context);
    return Scaffold(
      appBar: TAppBar(showBackArrow: true, title: "Order Review"),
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
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Order review saved. Payment and order APIs are not enabled yet.',
                ),
              ),
            );
            Navigator.pop(context);
          },
          child: const Text("Place order"),
        ),
      ),
    );
  }
}
