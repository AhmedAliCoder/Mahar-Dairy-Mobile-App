import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/widgets/animal_ai_prediction_panel.dart';
import 'package:mahar_dairy_farm/common/widgets/cards/attribute_card.dart';
import 'package:mahar_dairy_farm/common/widgets/text/section_heading.dart';
import 'package:mahar_dairy_farm/common/widgets/text/user_title_with_verify_icon.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/enums.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class TProductMetaData extends StatelessWidget {
  const TProductMetaData({super.key, required this.animal});

  final AnimalModel animal;

  @override
  Widget build(BuildContext context) {
    final price =
        animal.saleType == 'fixed' ? animal.fixedPrice : animal.startPrice;
    final location = [
      animal.area,
      animal.city,
    ].where((part) => part.isNotEmpty).join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${animal.breed} ${animal.animalType}'.trim(),
          softWrap: true,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          price.isEmpty ? 'Price unavailable' : 'Rs. $price',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: TColors.primaryColor,
          ),
        ),
        if (animal.aiPredictionStatus.isNotEmpty) ...[
          const SizedBox(height: TSizes.sm),
          AnimalAiPredictionPanel(
            price: animal.aiPrice,
            health: animal.aiHealth,
            status: animal.aiPredictionStatus,
          ),
        ],
        const SizedBox(height: 5),
        Row(
          children: [
            const Icon(Icons.location_on),
            const SizedBox(width: 2),
            Expanded(
              child: Text(
                location.isEmpty ? 'Location unavailable' : location,
                softWrap: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: TSizes.spaceBtwItems / 2),
        Row(
          children: [
            const Icon(Icons.person_outline, color: TColors.primaryColor),
            const SizedBox(width: TSizes.spaceBtwItems / 2),
            UserTitleWithVerifyIcon(
              title: 'Seller',
              textSize: TextSizes.large,
              isVerified: false,
            ),
          ],
        ),
        const SizedBox(height: TSizes.spaceBtwItems / 2),
        const Divider(),
        TSectionHeading(title: "Animal Details", showActionButton: false),
        const SizedBox(height: TSizes.spaceBtwItems / 2),
        GridView.count(
          padding: EdgeInsets.zero,
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.8,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: [
            AttributeCard(
              icon: Icons.pets,
              title: "Breed",
              value: animal.breed,
            ),
            AttributeCard(
              icon: Icons.wc,
              title: "Gender",
              value: animal.gender,
            ),
            AttributeCard(
              icon: Icons.calendar_today,
              title: "Age",
              value: animal.age,
            ),
            AttributeCard(
              icon: Icons.scale,
              title: "Weight",
              value: animal.weight,
            ),
            if (animal.gender.trim().toLowerCase() == 'female')
              AttributeCard(
                icon: Icons.local_drink,
                title: "Milk",
                value: animal.milk,
              ),
            AttributeCard(
              icon: Icons.color_lens,
              title: "Color",
              value: animal.color,
            ),
            if (animal.calves.isNotEmpty)
              AttributeCard(
                icon: Icons.pets,
                title: "Calves",
                value: animal.calves
                    .map((calf) => calf.gender)
                    .where((gender) => gender.isNotEmpty)
                    .fold(
                      '${animal.calves.length}',
                      (summary, gender) => '$summary, $gender',
                    ),
              ),
          ],
        ),
        if (animal.calves.isNotEmpty) ...[
          const SizedBox(height: TSizes.spaceBtwItems / 2),
          Text('Calf details', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: TSizes.xs),
          ...List.generate(animal.calves.length, (index) {
            final calf = animal.calves[index];
            final details = [
              if (calf.gender.isNotEmpty) calf.gender,
              if (calf.color.isNotEmpty) 'Color ${calf.color}',
              if (calf.age.isNotEmpty) 'Age ${calf.age}',
              if (calf.weight.isNotEmpty) 'Weight ${calf.weight}',
              if (calf.health.isNotEmpty) 'Health ${calf.health}',
            ];
            return Padding(
              padding: const EdgeInsets.only(bottom: TSizes.xs),
              child: Text('Calf ${index + 1}: ${details.join(', ')}'),
            );
          }),
        ],
      ],
    );
  }
}
