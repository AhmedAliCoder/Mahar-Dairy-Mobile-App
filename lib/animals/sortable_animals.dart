import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:mahar_dairy_farm/animals/shortdetail_animal_card.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class TSortableAnimals extends StatefulWidget {
  const TSortableAnimals({super.key});

  @override
  State<TSortableAnimals> createState() => _TSortableAnimalsState();
}

class _TSortableAnimalsState extends State<TSortableAnimals> {
  String? _type;
  late Future<List<AnimalModel>> _animals;

  @override
  void initState() {
    super.initState();
    _animals = _fetchAnimals();
  }

  Future<List<AnimalModel>> _fetchAnimals() {
    return AnimalRepository.instance.fetchAnimals(
      saleType: 'auction',
      type: _type,
      publicOnly: true,
    );
  }

  Future<void> _refresh() async {
    final request = _fetchAnimals();
    setState(() => _animals = request);
    await request;
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<AnimalModel>>(
        future: _animals,
        builder: (context, snapshot) {
          final animals = snapshot.data ?? const <AnimalModel>[];
          return ListView(
            padding: const EdgeInsets.all(TSizes.md),
            children: [
              DropdownButtonFormField<String?>(
                value: _type,
                decoration: const InputDecoration(
                  labelText: 'Animal type',
                  prefixIcon: Icon(Icons.sort),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('All auction listings'),
                  ),
                  ...['Cow', 'Buffalo', 'Goat', 'Sheep'].map(
                    (type) => DropdownMenuItem<String?>(
                      value: type,
                      child: Text(type),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _type = value;
                    _animals = _fetchAnimals();
                  });
                },
              ),
              const SizedBox(height: TSizes.spaceBtwItems),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.all(TSizes.lg),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (snapshot.hasError)
                Column(
                  children: [
                    Text('Unable to load auction listings: ${snapshot.error}'),
                    TextButton(
                      onPressed:
                          () => setState(() => _animals = _fetchAnimals()),
                      child: const Text('Try again'),
                    ),
                  ],
                )
              else if (animals.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(TSizes.md),
                  child: Text('No approved auction listings are available.'),
                )
              else
                ...animals.map(_buildAnimalCard),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAnimalCard(AnimalModel animal) {
    final price =
        animal.saleType == 'fixed' ? animal.fixedPrice : animal.startPrice;
    return ShortDetailAnimalCard(
      animal: animal,
      image: animal.mainImage,
      animalType: animal.animalType,
      breed: animal.breed,
      seller: 'Seller',
      basePrice: price,
      gender: animal.gender,
      age: animal.age,
      weight: animal.weight,
      milk: animal.milk,
      location: animal.city.isNotEmpty ? animal.city : animal.area,
      status: animal.status,
      aiPrice: animal.aiPrice,
      aiHealth: animal.aiHealth,
      auctionDuration: Duration(
        days: int.tryParse(animal.auctionDuration) ?? 0,
      ),
    );
  }
}
