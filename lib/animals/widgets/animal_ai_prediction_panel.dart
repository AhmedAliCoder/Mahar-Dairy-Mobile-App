import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class AnimalAiPredictionPanel extends StatelessWidget {
  const AnimalAiPredictionPanel({
    super.key,
    required this.price,
    required this.health,
    required this.status,
  });

  final String price;
  final String health;
  final String status;

  @override
  Widget build(BuildContext context) {
    final normalizedPrice = price.trim();
    final normalizedHealth = health.trim();
    final isReady = status.trim().toLowerCase() == 'ready';
    final isUnavailable = status.trim().toLowerCase() == 'unavailable';
    final hasPrediction =
        isReady && (normalizedPrice.isNotEmpty || normalizedHealth.isNotEmpty);

    if (!hasPrediction && !isUnavailable) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(TSizes.sm),
      decoration: BoxDecoration(
        color: isReady ? const Color(0xFFE8F5E9) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(TSizes.cardRadiusMd),
        border: Border.all(
          color: isReady ? const Color(0xFF198754) : Colors.grey.shade400,
        ),
      ),
      child:
          isUnavailable
              ? const Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: TSizes.iconSm,
                    color: Colors.grey,
                  ),
                  SizedBox(width: TSizes.xs),
                  Expanded(child: Text('AI prediction unavailable')),
                ],
              )
              : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (normalizedPrice.isNotEmpty)
                    Text(
                      'AI estimated price: Rs. $normalizedPrice',
                      softWrap: true,
                      style: const TextStyle(
                        color: TColors.primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  if (normalizedHealth.isNotEmpty) ...[
                    if (normalizedPrice.isNotEmpty)
                      const SizedBox(height: TSizes.xs),
                    Text(
                      'Predicted health: $normalizedHealth',
                      softWrap: true,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ],
              ),
    );
  }
}
