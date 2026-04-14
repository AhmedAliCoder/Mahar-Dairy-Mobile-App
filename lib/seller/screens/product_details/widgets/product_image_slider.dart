import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/appbar/appbar.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/curved_edges/curved_edges.dart';
import 'package:online_cattle_mandi/common/widgets/icon/circular_icon.dart';
import 'package:online_cattle_mandi/seller/screens/product_details/widgets/sub_cat_images.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';
import 'package:online_cattle_mandi/utils/helpers/helper_function.dart';

class TProductImageSlider extends StatelessWidget {
  const TProductImageSlider({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = THelperFunctions.isDarkMode(context);
    return TCurvedEdge(
      child: Container(
        color: dark ? TColors.darkerGrey : TColors.lightGrey,
        child: Stack(
          children: [
            //Main Large Image
            const SizedBox(
              height: 400,
              child: Image(
                fit: BoxFit.scaleDown,
                image: AssetImage("assets/cow/cow1.jpg"),
              ),
            ),
            //AppBar Icon
            const TAppBar(
              showBackArrow: true,
              actions: [
                TCircularIcon(
                  icon: Icons.favorite,
                  color: Colors.red,
                  backgroundColor: Colors.transparent,
                ),
              ],
            ),
            //Image Slider
            Positioned(
              right: 0,
              bottom: 30,
              left: 0,
              child: SizedBox(
                height: 80,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TSizes.defaultSpace,
                  ),
                  itemCount: 8,
                  scrollDirection: Axis.horizontal,
                  physics: const AlwaysScrollableScrollPhysics(),
                  separatorBuilder:
                      (context, index) =>
                          const SizedBox(width: TSizes.spaceBtwItems),
                  itemBuilder:
                      (context, index) => SubCategoryImages(
                        width: 80,
                        imageURL: "assets/cow/cow1.jpg",
                      ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
