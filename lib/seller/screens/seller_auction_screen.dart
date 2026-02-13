import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/appbar/appbar.dart';
import 'package:online_cattle_mandi/common/widgets/icon/messenger_icon.dart';
import 'package:online_cattle_mandi/common/widgets/icon/more_options.dart';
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: TSizes.md),
            child: Row(
              children: [
                TNotificationIcon(onPressed: () {}, iconColor: TColors.white),
                TMessageIcon(iconColor: TColors.white),
                TMoreOptionsIcon(iconColor: TColors.white),
              ],
            ),
          ),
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
    );
  }
}
