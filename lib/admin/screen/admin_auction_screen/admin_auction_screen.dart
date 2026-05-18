import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/add_animal_screen/add_animal_screen.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/icon/notification_icon.dart';
import 'package:mahar_dairy_farm/common/widgets/animals/sortable_animals.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class AdminAuctionScreen extends StatelessWidget {
  const AdminAuctionScreen({super.key});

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
            "Add New Animal",
            style: textTheme.headlineSmall?.copyWith(color: TColors.white),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}
