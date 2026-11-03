import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/widgets/animal_network_image.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class TRoundImage extends StatelessWidget {
  const TRoundImage({
    super.key,
    this.applyImageRadius = true,
    this.fit = BoxFit.cover,
    this.isNetworkImage = false,
    this.onPressed,
    required this.imageURL,
    this.height,
    this.width,
  });

  final String imageURL;
  final bool applyImageRadius;
  final BoxFit fit;
  final bool isNetworkImage;
  final VoidCallback? onPressed;
  final double? height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: ClipRRect(
        borderRadius:
            applyImageRadius
                ? const BorderRadius.only(
                  topLeft: Radius.circular(TSizes.md),
                  topRight: Radius.circular(TSizes.md),
                )
                : BorderRadius.zero,
        child: SizedBox(
          height: height,
          width: width,
          child:
              isNetworkImage
                  ? AnimalNetworkImage(url: imageURL, fit: fit)
                  : Image(image: AssetImage(imageURL), fit: fit),
        ),
      ),
    );
  }
}
