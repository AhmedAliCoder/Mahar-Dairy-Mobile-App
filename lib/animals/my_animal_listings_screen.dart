import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/add_animal_screen.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:mahar_dairy_farm/animals/shortdetail_animal_card.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class MyAnimalListingsScreen extends StatefulWidget {
  const MyAnimalListingsScreen({super.key});

  @override
  State<MyAnimalListingsScreen> createState() => _MyAnimalListingsScreenState();
}

class _MyAnimalListingsScreenState extends State<MyAnimalListingsScreen> {
  late Future<List<AnimalModel>> _animals;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _animals = AnimalRepository.instance.fetchAnimals(
      mine: true,
      publicOnly: false,
      limit: 100,
    );
  }

  Future<void> _refresh() async {
    setState(_load);
    await _animals;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: TAppBar(
      showBackArrow: true,
      title: 'My Listings',
      actions: [
        IconButton(
          tooltip: 'Add animal',
          onPressed:
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddAnimalScreen()),
              ).then((_) => _refresh()),
          icon: const Icon(Icons.add, color: Colors.white),
        ),
      ],
    ),
    body: RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<AnimalModel>>(
        future: _animals,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return ListView(
              children: [
                SizedBox(height: 220),
                Center(child: CircularProgressIndicator()),
              ],
            );
          }
          if (snapshot.hasError) {
            return ListView(
              padding: const EdgeInsets.all(TSizes.defaultSpace),
              children: [
                Text('Could not load your listings: ${snapshot.error}'),
                TextButton(onPressed: _refresh, child: const Text('Try again')),
              ],
            );
          }
          final animals = snapshot.data ?? const <AnimalModel>[];
          if (animals.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(TSizes.defaultSpace),
              children: [
                const SizedBox(height: 150),
                const Center(
                  child: Text(
                    'You have not submitted any animal listings yet.',
                  ),
                ),
                const SizedBox(height: TSizes.spaceBtwItems),
                Center(
                  child: ElevatedButton.icon(
                    onPressed:
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AddAnimalScreen(),
                          ),
                        ).then((_) => _refresh()),
                    icon: const Icon(Icons.add),
                    label: const Text('Add an animal'),
                  ),
                ),
              ],
            );
          }
          return ListView(
            padding: const EdgeInsets.all(TSizes.md),
            children: [
              ...animals.map(
                (animal) => Padding(
                  padding: const EdgeInsets.only(bottom: TSizes.spaceBtwItems),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ShortDetailAnimalCard(
                        animal: animal,
                        image: animal.mainImage,
                        animalType: animal.animalType,
                        breed: animal.breed,
                        seller: 'You',
                        basePrice: animal.salePrice,
                        gender: animal.gender,
                        age: animal.age,
                        weight: animal.weight,
                        milk: animal.milk,
                        location:
                            animal.city.isNotEmpty ? animal.city : animal.area,
                        status: animal.status,
                        aiPrice: '',
                        aiHealth: animal.health,
                        auctionDuration: Duration(
                          days: int.tryParse(animal.auctionDuration) ?? 0,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          'Listing status: ${animal.status.toUpperCase()}',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
