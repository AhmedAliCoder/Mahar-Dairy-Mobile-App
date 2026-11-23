import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/add_animal_screen.dart';
import 'package:mahar_dairy_farm/animals/my_animal_listings_screen.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/icon/notification_icon.dart';
import 'package:mahar_dairy_farm/user/screens/notification/notification_screen.dart';
import 'package:mahar_dairy_farm/animals/sortable_animals.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class UserAuctionScreen extends StatelessWidget {
  const UserAuctionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: TAppBar(
        appBarHeight: TSizes.appBarHeight,
        title: "Auction",
        backgroundColor: TColors.primaryColor,
        actions: [
          IconButton(
            tooltip: 'My Auctions',
            onPressed:
                () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MyAnimalListingsScreen(),
                  ),
                ),
            icon: const Icon(Icons.manage_search_outlined, color: Colors.white),
          ),
          TNotificationIcon(
            onPressed: () async {
              await Navigator.push<void>(
                context,
                MaterialPageRoute(builder: (_) => const NotificationScreen()),
              );
            },
            iconColor: TColors.white,
          ),
        ],
      ),
      body: const TSortableAnimals(),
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
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => AddAnimalScreen()),
            );
          },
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
