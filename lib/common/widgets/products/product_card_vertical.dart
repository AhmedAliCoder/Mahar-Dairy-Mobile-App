import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/styles/shadow.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/container/rounded_container.dart';
import 'package:online_cattle_mandi/common/widgets/image/t_rounded_image.dart';
import 'package:online_cattle_mandi/common/widgets/text/brand_title_with_verify_icon.dart';
import 'package:online_cattle_mandi/common/widgets/text/product_price_text.dart';
import 'package:online_cattle_mandi/common/widgets/text/product_title_text.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';
import 'package:online_cattle_mandi/utils/helpers/helper_function.dart';

class TProductCardVertical extends StatelessWidget {
  const TProductCardVertical({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = THelperFunctions.isDarkMode(context);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const Placeholder()),
        );
      },
      child: Container(
        width: 180,
        padding: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          boxShadow: [TShadowStyle.verticalProductShadow],
          borderRadius: BorderRadius.circular(TSizes.productImageRadius),
          color: dark ? TColors.darkGrey : TColors.lightGrey,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            /// Thumbnail + Discount + Wishlist
            TRoundedContainer(
              height: 120,
              padding: const EdgeInsets.all(TSizes.sm),
              backgroundColor: dark ? TColors.dark : TColors.light,
              child: Stack(
                children: [
                  const TRoundImage(
                    imageURL: "assets/goat/goat2.jpg",
                    applyImageRadius: true,
                  ),

                  /// Sale Status
                  Positioned(
                    top: 12,
                    child: TRoundedContainer(
                      radius: TSizes.sm,
                      backgroundColor: TColors.live,
                      padding: const EdgeInsets.symmetric(
                        horizontal: TSizes.sm,
                        vertical: TSizes.xs,
                      ),
                      child: Text(
                        "Live",
                        style: Theme.of(
                          context,
                        ).textTheme.labelLarge!.apply(color: TColors.black),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: TSizes.spaceBtwItems / 2),

            /// Product Details
            Padding(
              padding: const EdgeInsets.only(left: TSizes.sm),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const TProductTitleText(
                    title: "Kamori Bakri",
                    smallSize: true,
                  ),

                  const SizedBox(height: TSizes.spaceBtwItems / 2),
                  const TBrandTitleWithVerifyIcon(title: "Nike"),

                  const SizedBox(height: TSizes.spaceBtwItems / 2),

                  /// Price + Add to Cart
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(child: TProductPriceText(price: '35.5')),
                      Container(
                        width: TSizes.iconMd * 1.2,
                        height: TSizes.iconMd * 1.2,
                        decoration: const BoxDecoration(
                          color: TColors.dark,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(TSizes.cardRadiusMd),
                            bottomRight: Radius.circular(
                              TSizes.productImageRadius,
                            ),
                          ),
                        ),
                        child: const Center(
                          child: Icon(Icons.add, color: TColors.white),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
