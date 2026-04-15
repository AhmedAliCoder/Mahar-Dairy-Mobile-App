import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/icon/circular_icon.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';

class TUserProfileTile extends StatelessWidget {
  const TUserProfileTile({super.key, this.onPressed});

  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          const TCircularIcon(icon: Icons.person, width: 50, height: 50),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Code With Ali",
                  style: Theme.of(
                    context,
                  ).textTheme.headlineSmall!.apply(color: TColors.white),
                ),
                Text(
                  "ahmedaleesindhi@gmail.com",
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall!.apply(color: TColors.textWhite),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onPressed,
            icon: const Icon(Icons.edit_square, color: TColors.white),
          ),
        ],
      ),
    );
  }
}
