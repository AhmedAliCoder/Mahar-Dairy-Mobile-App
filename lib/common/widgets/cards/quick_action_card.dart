import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/common/styles/shadow.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class QuickActionCard extends StatelessWidget {
  final IconData icon; // number ko icon se replace kiya
  final String title;
  final Color color;
  final int positionIndex;
  final VoidCallback onTap;

  const QuickActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.color,
    required this.positionIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    // Determine circle position and text alignment based on positionIndex
    double? circleTop;
    double? circleBottom;
    double? circleLeft;
    double? circleRight;

    Alignment textAlignment = Alignment.centerLeft;

    switch (positionIndex % 4) {
      case 0: // Bottom Right
        circleBottom = -50;
        circleRight = -50;
        textAlignment = Alignment.topLeft;
        break;
      case 1: // Bottom Left
        circleBottom = -50;
        circleLeft = -50;
        textAlignment = Alignment.topRight;
        break;
      case 2: // Top Right
        circleTop = -50;
        circleRight = -50;
        textAlignment = Alignment.bottomLeft;
        break;
      case 3: // Top Left
        circleTop = -50;
        circleLeft = -50;
        textAlignment = Alignment.bottomRight;
        break;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 80,
        decoration: BoxDecoration(
          color: TColors.white,
          borderRadius: BorderRadius.circular(TSizes.borderRadiusLg),
          border: Border.all(color: color, width: 2),
          boxShadow: [TShadowStyle.verticalProductShadow],
        ),
        child: Stack(
          children: [
            // Colored Circle
            Positioned(
              top: circleTop,
              bottom: circleBottom,
              left: circleLeft,
              right: circleRight,
              child: Container(
                height: 90,
                width: 90,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ),

            // Text + Icon Content
            Align(
              alignment: textAlignment,
              child: Padding(
                padding: const EdgeInsets.all(TSizes.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment:
                      textAlignment.x < 0
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, color: color, size: 24), // Icon show
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium?.copyWith(
                              color: color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
