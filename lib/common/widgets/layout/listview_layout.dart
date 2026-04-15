import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class TListViewLayout extends StatelessWidget {
  const TListViewLayout({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: itemCount,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),

      // 👇 spacing between items (same as grid spacing)
      separatorBuilder:
          (context, index) =>
              Divider(), // SizedBox(height: TSizes.gridViewSpacing),

      itemBuilder: itemBuilder,
    );
  }
}
