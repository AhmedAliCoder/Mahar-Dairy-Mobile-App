import 'package:flutter/material.dart';

class CircleImage extends StatelessWidget {
  const CircleImage({
    super.key,
    required this.imageURL,
    this.radius = 20,
    this.isNetworkImage = false,
  });

  final String imageURL;
  final double radius;
  final bool isNetworkImage;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundImage:
          isNetworkImage
              ? NetworkImage(imageURL)
              : AssetImage(imageURL) as ImageProvider,
    );
  }
}
