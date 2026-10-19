import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/add_animal_screen.dart';
import 'package:mahar_dairy_farm/animals/providers/animal_provider.dart';
import 'package:mahar_dairy_farm/animals/shortdetail_animal_card.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/container/search_container.dart';
import 'package:mahar_dairy_farm/common/widgets/icon/notification_icon.dart';
import 'package:mahar_dairy_farm/user/screens/notification/notification_screen.dart';
import 'package:mahar_dairy_farm/common/widgets/layout/listview_layout.dart';
import 'package:mahar_dairy_farm/common/widgets/text/section_heading.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:provider/provider.dart';

class AdminAnimalScreen extends StatefulWidget {
  const AdminAnimalScreen({super.key});

  @override
  State<AdminAnimalScreen> createState() => _AdminAnimalScreenState();
}

class _AdminAnimalScreenState extends State<AdminAnimalScreen> {
  final Set<String> _moderatingAnimalIds = {};
  String? _search;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AnimalProvider>().loadAnimals(
        publicOnly: false,
        status: 'pending',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TAppBar(
        title: "Manage Animal",
        actions: [
          TNotificationIcon(
            onPressed:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotificationScreen()),
                ),
            iconColor: TColors.white,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed:
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddAnimalScreen()),
            ),
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh:
            () => context.read<AnimalProvider>().loadAnimals(
              publicOnly: false,
              status: 'pending',
              search: _search,
              refresh: true,
            ),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(TSizes.md),
            child: Column(
              children: [
                TSearchContainer(
                  text:
                      _search == null
                          ? "Search animals..."
                          : "Search: $_search",
                  onTap: _searchAnimals,
                ),
                const TSectionHeading(title: "Pending review"),
                Consumer<AnimalProvider>(
                  builder: (context, provider, _) {
                    if (provider.isLoading) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (provider.errorMessage != null) {
                      return Column(
                        children: [
                          Text(provider.errorMessage!),
                          TextButton(
                            onPressed:
                                () => provider.loadAnimals(
                                  publicOnly: false,
                                  status: 'pending',
                                  search: _search,
                                ),
                            child: const Text('Try again'),
                          ),
                        ],
                      );
                    }
                    if (provider.animals.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(TSizes.md),
                        child: Text('No animals pending moderation.'),
                      );
                    }

                    return TListViewLayout(
                      itemCount: provider.animals.length,
                      itemBuilder: (context, index) {
                        final animal = provider.animals[index];
                        final isModerating = _moderatingAnimalIds.contains(
                          animal.id,
                        );
                        return Column(
                          children: [
                            ShortDetailAnimalCard(
                              animal: animal,
                              image: animal.mainImage,
                              breed: animal.breed,
                              animalType: animal.animalType,
                              seller: 'Seller',
                              basePrice:
                                  animal.fixedPrice.isNotEmpty
                                      ? animal.fixedPrice
                                      : animal.startPrice,
                              gender: animal.gender,
                              age: animal.age,
                              weight: animal.weight,
                              milk: animal.milk,
                              location:
                                  animal.city.isNotEmpty
                                      ? animal.city
                                      : animal.area,
                              status: animal.status,
                              aiPrice: '',
                              aiHealth: animal.health,
                              auctionDuration: Duration(
                                days: int.tryParse(animal.auctionDuration) ?? 0,
                              ),
                            ),
                            if (animal.status == 'pending')
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed:
                                          isModerating
                                              ? null
                                              : () => _moderate(
                                                animal.id,
                                                'reject',
                                              ),
                                      child: const Text('Reject'),
                                    ),
                                  ),
                                  const SizedBox(width: TSizes.sm),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed:
                                          isModerating
                                              ? null
                                              : () => _moderate(
                                                animal.id,
                                                'approve',
                                              ),
                                      child:
                                          isModerating
                                              ? const SizedBox(
                                                height: 18,
                                                width: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                    ),
                                              )
                                              : const Text('Approve & publish'),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: TSizes.spaceBtwSection),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _moderate(String animalId, String action) async {
    setState(() => _moderatingAnimalIds.add(animalId));
    try {
      await context.read<AnimalProvider>().moderateAnimal(
        animalId: animalId,
        action: action,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            action == 'approve'
                ? 'Animal approved and published.'
                : 'Animal rejected.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _moderatingAnimalIds.remove(animalId));
    }
  }

  Future<void> _searchAnimals() async {
    final searchController = TextEditingController(text: _search ?? '');
    final query = await showDialog<String>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Search pending listings'),
            content: TextField(
              controller: searchController,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onSubmitted: Navigator.of(dialogContext).pop,
              decoration: const InputDecoration(
                hintText: 'Breed, type, city...',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed:
                    () => Navigator.of(
                      dialogContext,
                    ).pop(searchController.text.trim()),
                child: const Text('Search'),
              ),
            ],
          ),
    );
    searchController.dispose();
    if (query == null || !mounted) return;
    _search = query.isEmpty ? null : query;
    await context.read<AnimalProvider>().loadAnimals(
      publicOnly: false,
      status: 'pending',
      search: _search,
    );
  }
}
