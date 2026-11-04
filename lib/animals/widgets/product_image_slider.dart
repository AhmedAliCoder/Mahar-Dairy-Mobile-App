import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/widgets/animal_network_image.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/curved_edges/curved_edges.dart';
import 'package:mahar_dairy_farm/common/widgets/icon/circular_icon.dart';
import 'package:mahar_dairy_farm/animals/widgets/sub_cat_images.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';

class TProductImageSlider extends StatelessWidget {
  const TProductImageSlider({
    super.key,
    required this.animal,
    required this.selectedImage,
    required this.onImageSelected,
  });

  final AnimalModel animal;
  final String selectedImage;
  final ValueChanged<String> onImageSelected;

  @override
  Widget build(BuildContext context) {
    final dark = THelperFunctions.isDarkMode(context);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final images =
        [
          animal.mainImage,
          ...animal.extraImages,
        ].where((image) => image.isNotEmpty).toSet().toList();
    return TCurvedEdge(
      child: Container(
        color: dark ? TColors.darkerGrey : TColors.lightGrey,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxImageHeight = (screenHeight * 0.55).clamp(160.0, 400.0);
            final imageHeight = (constraints.maxWidth * 0.9).clamp(
              160.0,
              maxImageHeight,
            );

            return Stack(
              children: [
                SizedBox(
                  height: imageHeight,
                  width: double.infinity,
                  child:
                      selectedImage.isEmpty
                          ? const Icon(Icons.pets, size: 80)
                          : AnimalNetworkImage(
                            url: selectedImage,
                            fit: BoxFit.contain,
                            errorBuilder:
                                (context, error, stackTrace) => const Icon(
                                  Icons.broken_image_outlined,
                                  size: 72,
                                ),
                          ),
                ),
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
                if (images.length > 1)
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
                        itemCount: images.length,
                        scrollDirection: Axis.horizontal,
                        separatorBuilder:
                            (context, index) =>
                                const SizedBox(width: TSizes.spaceBtwItems),
                        itemBuilder:
                            (context, index) => SubCategoryImages(
                              width: 80,
                              imageURL: images[index],
                              isNetworkImage: true,
                              onPressed: () => onImageSelected(images[index]),
                            ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
