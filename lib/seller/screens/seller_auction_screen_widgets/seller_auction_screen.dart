import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/appbar/appbar.dart';
import 'package:online_cattle_mandi/common/widgets/icon/notification_icon.dart';
import 'package:online_cattle_mandi/common/widgets/animals/sortable_animals.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class SellerAuctionScreen extends StatelessWidget {
  const SellerAuctionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: TAppBar(
        appBarHeight: TSizes.appBarHeight,
        title: Text(
          "Auction",
          style: textTheme.headlineMedium?.copyWith(color: TColors.white),
        ),
        backgroundColor: TColors.primaryColor,
        actions: [
          TNotificationIcon(onPressed: () {}, iconColor: TColors.white),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(TSizes.md),
              child: TSortableAnimals(),
            ),
          ],
        ),
      ),
      floatingActionButton: SizedBox(
        width: 230,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: TColors.primaryColor,
            elevation: 0, // shadow remove
            side: BorderSide.none, // border remove
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          onPressed: () {},
          icon: const Icon(
            Icons.add,
            size: TSizes.iconMd,
            color: TColors.white,
          ),
          label: Text(
            "Start New Auction",
            style: textTheme.headlineSmall?.copyWith(color: TColors.white),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}
