import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/animals/cattle_detail_screen.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/common/styles/shadow.dart';
import 'package:mahar_dairy_farm/animals/widgets/animal_attribute.dart';
import 'package:mahar_dairy_farm/animals/widgets/auction_countdown.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/container/rounded_container.dart';
import 'package:mahar_dairy_farm/common/widgets/image/rec_rounded_image.dart';
import 'package:mahar_dairy_farm/common/widgets/text/product_price_text.dart';
import 'package:mahar_dairy_farm/common/widgets/text/animal_type_text.dart';
import 'package:mahar_dairy_farm/common/widgets/text/user_title_with_verify_icon.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/enums.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class ShortDetailAnimalCard extends StatefulWidget {
  final String image;
  final String animalType;
  final String breed;
  final String seller;
  final String basePrice;
  final String gender;
  final String age;
  final String weight;
  final String milk;
  final String location;
  final String status;
  final String aiPrice;
  final String aiHealth;
  final Duration auctionDuration;
  final AnimalModel? animal;

  const ShortDetailAnimalCard({
    super.key,
    this.image = '',
    this.animalType = '',
    this.breed = '',
    this.seller = '',
    this.basePrice = '',
    this.gender = '',
    this.age = '',
    this.weight = '',
    this.milk = '',
    this.location = '',
    this.status = '',
    this.aiPrice = '',
    this.aiHealth = '',
    this.auctionDuration = const Duration(),
    this.animal,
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
    remainingTime = _remainingUntilAuctionEnds();
    if (remainingTime > Duration.zero) startTimer();
  }

  Duration _remainingUntilAuctionEnds() {
    final endAt = widget.animal?.auctionEndDateTime;
    if (endAt == null) {
      return widget.animal?.status == 'closed'
          ? Duration.zero
          : widget.auctionDuration;
    }
    final remaining = endAt.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  Duration _auctionLength() {
    final animal = widget.animal;
    if (animal?.auctionEndDateTime != null && animal?.createdAt != null) {
      final length = animal!.auctionEndDateTime!.difference(animal.createdAt!);
      if (length > Duration.zero) return length;
    }
    return widget.auctionDuration;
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
  void didUpdateWidget(covariant ShortDetailAnimalCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animal?.id != widget.animal?.id ||
        oldWidget.animal?.auctionEndDateTime !=
            widget.animal?.auctionEndDateTime) {
      countdownTimer?.cancel();
      remainingTime = _remainingUntilAuctionEnds();
      if (remainingTime > Duration.zero) startTimer();
    }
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
      case "approved":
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
    final auctionLength = _auctionLength();
    final cardAnimal =
        widget.animal ??
        AnimalModel(
          id: '',
          ownerId: '',
          animalType: widget.animalType,
          breed: widget.breed,
          gender: widget.gender,
          age: widget.age,
          color: '',
          weight: widget.weight,
          health: widget.aiHealth,
          vaccinationStatus: '',
          vaccinationDetails: '',
          milk: widget.milk,
          lactation: '',
          breedingInfo: '',
          saleType: 'auction',
          startPrice: widget.basePrice,
          bidIncrement: '',
          auctionDuration: widget.auctionDuration.inDays.toString(),
          auctionStartDateTime: null,
          auctionEndDateTime: null,
          fixedPrice: widget.basePrice,
          city: widget.location,
          area: '',
          description: '',
          mainImage: widget.image,
          extraImages: const [],
          videoUrl: '',
          status: widget.status,
          moderationNote: '',
          createdAt: null,
        );
    final isAuctionEnded =
        cardAnimal.saleType == 'auction' &&
        (cardAnimal.status == 'closed' ||
            (cardAnimal.status == 'approved' &&
                remainingTime <= Duration.zero));
    final isLive =
        widget.status.toLowerCase() == 'live' ||
        (cardAnimal.saleType == 'auction' &&
            (cardAnimal.status == 'approved' || isAuctionEnded));
    final isFemale = cardAnimal.gender.trim().toLowerCase() == 'female';
    final imageUrl =
        widget.image.isNotEmpty ? widget.image : cardAnimal.mainImage;
    final isNetworkImage = Uri.tryParse(imageUrl)?.hasScheme ?? false;
    final predictedPrice =
        cardAnimal.aiPredictedPrice ?? double.tryParse(widget.aiPrice);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CattleDetailScreen(animal: cardAnimal),
          ),
        );
      },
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
                TRoundImage(
                  imageURL: imageUrl.isEmpty ? 'assets/cow/cow2.jpg' : imageUrl,
                  isNetworkImage: isNetworkImage,
                  applyImageRadius: true,
                ),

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
                      isAuctionEnded
                          ? 'Auction Ended'
                          : widget.status == 'approved'
                          ? 'Live'
                          : widget.status,
                      style: Theme.of(
                        context,
                      ).textTheme.labelLarge!.copyWith(color: TColors.black),
                    ),
                  ),
                ),

                /// AUCTION TIMER
                if (isLive)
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
                        formatAuctionRemaining(remainingTime),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                /// PROGRESS BAR
                if (isLive && auctionLength > Duration.zero)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: LinearProgressIndicator(
                      value: (remainingTime.inSeconds / auctionLength.inSeconds)
                          .clamp(0.0, 1.0),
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
                  AnimalTypeText(title: widget.animalType),
                  Text(
                    widget.breed,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  UserTitleWithVerifyIcon(
                    title: widget.seller.isEmpty ? 'Seller' : widget.seller,
                    textSize: TextSizes.medium,
                    isVerified: false,
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        size: TSizes.iconSm,
                        color: TColors.primaryColor,
                      ),
                      const SizedBox(width: TSizes.xs),
                      Text(
                        widget.location,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                  Divider(color: TColors.black),
                  Row(
                    spacing: 10,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: AnimalAttribute(
                          icon: Icons.transgender,
                          title: "Gender",
                          text: widget.gender,
                        ),
                      ),
                      //const SizedBox(width: TSizes.xl),
                      Expanded(
                        child: AnimalAttribute(
                          icon: Icons.cake,
                          title: "Age",
                          text: widget.age,
                        ),
                      ),
                    ],
                  ),
                  Divider(color: TColors.black),
                  Row(
                    spacing: 10,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: AnimalAttribute(
                          icon: Icons.monitor_weight,
                          title: "Weight",
                          text: widget.weight,
                        ),
                      ),
                      if (isFemale)
                        Expanded(
                          child: AnimalAttribute(
                            icon: Icons.local_drink,
                            title: "Milk",
                            text: widget.milk,
                          ),
                        ),
                    ],
                  ),
                  if (cardAnimal.calves.isNotEmpty) ...[
                    Divider(color: TColors.black),
                    Text(
                      'Calves',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: TSizes.xs),
                    ...List.generate(cardAnimal.calves.length, (index) {
                      final calf = cardAnimal.calves[index];
                      final details = [
                        if (calf.gender.isNotEmpty) calf.gender,
                        if (calf.color.isNotEmpty) 'Color ${calf.color}',
                        if (calf.age.isNotEmpty) 'Age ${calf.age}',
                        if (calf.weight.isNotEmpty) 'Weight ${calf.weight}',
                        if (calf.health.isNotEmpty) 'Health ${calf.health}',
                      ];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: TSizes.xs),
                        child: Text(
                          'Calf ${index + 1}: ${details.join(', ')}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      );
                    }),
                  ],
                  Divider(color: TColors.black),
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
                    child: AnimalBasePriceText(
                      price: widget.basePrice,
                      label:
                          cardAnimal.saleType == 'fixed'
                              ? 'Asking price: '
                              : 'Starting bid: ',
                    ),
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
            if (predictedPrice != null &&
                predictedPrice.isFinite &&
                predictedPrice > 0)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(
                  TSizes.sm,
                  0,
                  TSizes.sm,
                  TSizes.sm,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: TSizes.sm,
                  vertical: TSizes.xs,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(TSizes.cardRadiusMd),
                ),
                child: Text(
                  'AI price: Rs. ${NumberFormat('#,##0.##', 'en_US').format(predictedPrice)}',
                  style: const TextStyle(
                    color: Color(0xFF14532D),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            if (cardAnimal.aiPredictedHealth.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(
                  TSizes.sm,
                  0,
                  TSizes.sm,
                  TSizes.sm,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: TSizes.sm,
                  vertical: TSizes.xs,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(TSizes.cardRadiusMd),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.health_and_safety_outlined,
                      size: TSizes.iconSm,
                      color: Color(0xFF14532D),
                    ),
                    const SizedBox(width: TSizes.xs),
                    Expanded(
                      child: Text(
                        'AI health: ${cardAnimal.aiPredictedHealth}',
                        style: const TextStyle(
                          color: Color(0xFF14532D),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
