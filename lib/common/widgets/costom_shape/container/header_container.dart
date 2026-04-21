import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/container/circular_container.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';

class TPrimaryHeaderContainer extends StatelessWidget {
  final Widget child;
  final double height;

  const TPrimaryHeaderContainer({
    super.key,
    required this.child,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Container(
        color: TColors.primaryColor,
        padding: const EdgeInsets.all(0),
        child: Stack(
          children: [
            // Background circular shapes
            Positioned(
              top: -80,
              right: -180,
              child: TCircularContainer(
                backgroundColor: TColors.textWhite.withOpacity(0.08),
              ),
            ),
            Positioned(
              top: 350,
              left: -200,
              child: TCircularContainer(
                backgroundColor: TColors.textWhite.withOpacity(0.1),
              ),
            ),

            //  Your content (AppBar, Search bar, Heading, etc.)
            Positioned.fill(
              child: Padding(padding: const EdgeInsets.all(20), child: child),
            ),
          ],
        ),
      ),
    );
  }
}
