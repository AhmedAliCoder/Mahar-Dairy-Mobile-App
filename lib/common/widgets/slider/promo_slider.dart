import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/container/circular_container.dart';
import 'package:mahar_dairy_farm/common/widgets/image/rec_rounded_image.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class TPromoSlider extends StatefulWidget {
  const TPromoSlider({super.key, required this.banners});

  final List<String> banners;

  @override
  State<TPromoSlider> createState() => _TPromoSliderState();
}

class _TPromoSliderState extends State<TPromoSlider> {
  int _currentIndex = 0; // track current carousel index

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CarouselSlider(
          options: CarouselOptions(
            height: 180,
            viewportFraction: 1,
            onPageChanged: (index, reason) {
              setState(() {
                _currentIndex = index; // update index on page change
              });
            },
          ),
          items:
              widget.banners.map((url) => TRoundImage(imageURL: url)).toList(),
        ),
        const SizedBox(height: TSizes.spaceBtwItems),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < widget.banners.length; i++)
              TCircularContainer(
                height: 5,
                width: 20,
                margin: const EdgeInsets.only(right: 10),
                backgroundColor:
                    _currentIndex == i ? TColors.secondaryColor : TColors.white,
              ),
          ],
        ),
      ],
    );
  }
}
