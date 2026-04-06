import 'dart:async';
import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/styles/shadow.dart';
import 'package:online_cattle_mandi/common/widgets/animals/animal_attribute.dart';
import 'package:online_cattle_mandi/common/widgets/costom_shape/container/rounded_container.dart';
import 'package:online_cattle_mandi/common/widgets/image/rec_rounded_image.dart';
import 'package:online_cattle_mandi/common/widgets/text/product_price_text.dart';
import 'package:online_cattle_mandi/common/widgets/text/animal_title_text.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';

class ShortDetailAnimalCard extends StatefulWidget {
  final String image;
  final String animalType;
  final String breed;
  final String basePrice;
  final String age;
  final String weight;
  final String milk;
  final String location;
  final String status;
  final String aiPrice;
  final String aiHealth;
  final Duration auctionDuration;

  const ShortDetailAnimalCard({
    super.key,
    required this.image,
    required this.animalType,
    required this.breed,
    required this.basePrice,
    required this.age,
    required this.weight,
    required this.milk,
    required this.location,
    required this.status,
    required this.aiPrice,
    required this.aiHealth,
    required this.auctionDuration,
  });

  @override
  State<ShortDetailAnimalCard> createState() => _ShortDetailAnimalCardState();
}

class _ShortDetailAnimalCardState extends State<ShortDetailAnimalCard> {
  late Duration remainingTime;
  Timer? countdownTimer;

  @override
  void initState() {
    super.initState();
    remainingTime = widget.auctionDuration;
    startTimer();
  }

  void startTimer() {
    countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (remainingTime.inSeconds <= 0) {
        timer.cancel();
        setState(() {});
      } else {
        setState(() {
          remainingTime = Duration(seconds: remainingTime.inSeconds - 1);
        });
      }
    });
  }

  @override
  void dispose() {
    countdownTimer?.cancel();
    super.dispose();
  }

  String formatTime(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
  }

  Color getStatusColor() {
    switch (widget.status.toLowerCase()) {
      case "live":
        return Colors.red;
      case "sold":
        return Colors.green;
      case "unsold":
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        margin: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: TColors.secondaryColor,
          boxShadow: [TShadowStyle.verticalProductShadow],
          borderRadius: BorderRadius.circular(TSizes.productImageRadius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// IMAGE SECTION + STATUS + TIMER + PROGRESS BAR
            Stack(
              children: [
                TRoundImage(imageURL: widget.image, applyImageRadius: true),

                /// STATUS BADGE
                Positioned(
                  top: 10,
                  left: 10,
                  child: TRoundedContainer(
                    radius: TSizes.sm,
                    backgroundColor: getStatusColor(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: TSizes.sm,
                      vertical: TSizes.xs,
                    ),
                    child: Text(
                      widget.status,
                      style: Theme.of(
                        context,
                      ).textTheme.labelLarge!.copyWith(color: TColors.black),
                    ),
                  ),
                ),

                /// AUCTION TIMER
                if (widget.status.toLowerCase() == 'live')
                  Positioned(
                    top: 10,
                    right: 10,
                    child: TRoundedContainer(
                      radius: TSizes.sm,
                      backgroundColor: Colors.black54,
                      padding: const EdgeInsets.symmetric(
                        horizontal: TSizes.sm,
                        vertical: TSizes.xs,
                      ),
                      child: Text(
                        formatTime(remainingTime),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                /// PROGRESS BAR
                if (widget.status.toLowerCase() == 'live')
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: LinearProgressIndicator(
                      value:
                          remainingTime.inSeconds /
                          widget.auctionDuration.inSeconds,
                      backgroundColor: Colors.white24,
                      valueColor: AlwaysStoppedAnimation(TColors.primaryColor),
                      minHeight: 4,
                    ),
                  ),
              ],
            ),

            const SizedBox(height: TSizes.spaceBtwItems / 2),

            /// DETAILS
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: TSizes.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.breed,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  AnimalTitleText(title: widget.animalType),
                  const SizedBox(height: TSizes.xs),
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 14),
                      const SizedBox(width: TSizes.xs),
                      Text(
                        widget.location,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: TSizes.xs),
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        size: TSizes.iconSm,
                        color: TColors.primaryColor,
                      ),
                      const SizedBox(width: TSizes.xs),
                      Text(
                        "AI Price: ${widget.aiPrice}",
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Icon(
                        Icons.health_and_safety,
                        size: TSizes.iconSm,
                        color: TColors.primaryColor,
                      ),
                      const SizedBox(width: TSizes.xs),
                      Text(
                        "AI Health: ${widget.aiHealth}",
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: TSizes.xs),
                  AnimalAttribute(icon: Icons.cake, text: widget.age),
                  AnimalAttribute(
                    icon: Icons.monitor_weight,
                    text: widget.weight,
                  ),
                  AnimalAttribute(icon: Icons.local_drink, text: widget.milk),
                  const SizedBox(height: TSizes.xs),
                ],
              ),
            ),

            /// PRICE + BUTTON
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: TSizes.sm),
                    child: AnimalBasePriceText(price: widget.basePrice),
                  ),
                ),
                Container(
                  width: TSizes.iconMd * 1.2,
                  height: TSizes.iconMd * 1.2,
                  decoration: const BoxDecoration(
                    color: TColors.dark,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(TSizes.cardRadiusMd),
                      bottomRight: Radius.circular(TSizes.productImageRadius),
                    ),
                  ),
                  child: const Icon(Icons.arrow_forward, color: TColors.white),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
