import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class SubCategoryImages extends StatelessWidget {
  const SubCategoryImages({
    super.key,
    this.fit = BoxFit.cover,
    this.isNetworkImage = false,
    this.onPressed,
    required this.imageURL,
    this.height,
    this.width,
  });

  final String imageURL;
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
        borderRadius: const BorderRadius.all(Radius.circular(TSizes.lg)),
        child: SizedBox(
          height: height,
          width: width,
          child: Image(
            fit: fit,
            image:
                isNetworkImage
                    ? NetworkImage(imageURL)
                    : AssetImage(imageURL) as ImageProvider,
          ),
        ),
      ),
    );
  }
}
