import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

class AnimalListingConfirmationScreen extends StatefulWidget {
  const AnimalListingConfirmationScreen({
    required this.animal,
    required this.mainImage,
    required this.extraImages,
    required this.video,
    required this.onConfirm,
    super.key,
  });

  final AnimalModel animal;
  final XFile mainImage;
  final List<XFile> extraImages;
  final XFile? video;
  final Future<void> Function() onConfirm;

  @override
  State<AnimalListingConfirmationScreen> createState() =>
      _AnimalListingConfirmationScreenState();
}

class _AnimalListingConfirmationScreenState
    extends State<AnimalListingConfirmationScreen> {
  bool _isSaving = false;
  String? _errorMessage;

  Future<void> _confirm() async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.onConfirm();
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = error.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final animal = widget.animal;

    return Scaffold(
      appBar: const TAppBar(
        title: 'Review Animal Listing',
        backgroundColor: TColors.primaryColor,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SelectedImage(file: widget.mainImage, label: 'Main image'),
          if (widget.extraImages.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Additional images (${widget.extraImages.length})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: widget.extraImages.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder:
                    (_, index) => _SelectedImage(
                      file: widget.extraImages[index],
                      label: 'Image ${index + 1}',
                      width: 112,
                    ),
              ),
            ),
          ],
          if (widget.video != null)
            _DetailRow(label: 'Video', value: widget.video!.name),
          const SizedBox(height: 16),
          _details(animal),
          if (animal.calves.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Calves', style: Theme.of(context).textTheme.titleMedium),
            for (var index = 0; index < animal.calves.length; index++)
              _DetailRow(
                label: 'Calf ${index + 1}',
                value: [
                  animal.calves[index].gender,
                  animal.calves[index].color,
                  animal.calves[index].age,
                  animal.calves[index].weight,
                  animal.calves[index].health,
                ].where((value) => value.trim().isNotEmpty).join(', '),
              ),
          ],
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed:
                    _isSaving ? null : () => Navigator.of(context).pop(false),
                child: const Text('Back'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _isSaving ? null : _confirm,
                child:
                    _isSaving
                        ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : const Text('Confirm'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _details(AnimalModel animal) {
    final details = <(String, String)>[
      ('Animal type', animal.animalType),
      ('Breed', animal.breed),
      ('Gender', animal.gender),
      ('Age', animal.age),
      ('Color', animal.color),
      ('Weight', animal.weight),
      ('Health', animal.health),
      ('Vaccination status', animal.vaccinationStatus),
      ('Vaccination details', animal.vaccinationDetails),
      ('Milk production', animal.milk),
      ('Lactation', animal.lactation),
      ('Breeding information', animal.breedingInfo),
      ('Sale type', animal.saleType == 'auction' ? 'Auction' : 'Fixed price'),
      if (animal.saleType == 'auction') ...[
        ('Starting price', 'PKR ${animal.startPrice}'),
        ('Auction duration', '${animal.auctionDuration} days'),
      ] else ...[
        ('Fixed price', 'PKR ${animal.fixedPrice}'),
        if (animal.discountPrice.isNotEmpty)
          ('Discount price', 'PKR ${animal.discountPrice}'),
      ],
      ('City / location', animal.city),
      ('Area', animal.area),
      ('Description', animal.description),
      (
        'Listing status',
        animal.status == 'pending' ? 'Pending admin approval' : animal.status,
      ),
      if (animal.aiPredictedPrice != null)
        ('AI estimated price', 'PKR ${animal.aiPredictedPrice}'),
      if (animal.aiPredictedHealth.isNotEmpty)
        ('AI health estimate', animal.aiPredictedHealth),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Listing details', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        for (final (label, value) in details)
          if (value.trim().isNotEmpty) _DetailRow(label: label, value: value),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 132,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

class _SelectedImage extends StatelessWidget {
  const _SelectedImage({required this.file, required this.label, this.width});

  final XFile file;
  final String label;
  final double? width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: 180,
    child: FutureBuilder<Uint8List>(
      future: file.readAsBytes(),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (bytes == null || bytes.isEmpty) {
          return _imageFallback(label);
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            bytes,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _imageFallback(label),
          ),
        );
      },
    ),
  );

  Widget _imageFallback(String label) => Container(
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Colors.black12,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(label),
  );
}
