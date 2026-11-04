import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/providers/animal_provider.dart';
import 'package:mahar_dairy_farm/animals/shortdetail_animal_card.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/container/header_container.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/container/search_container.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/curved_edges/curved_edges.dart';
import 'package:mahar_dairy_farm/common/widgets/homeAppBar/home_appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/layout/listview_layout.dart';
import 'package:mahar_dairy_farm/common/widgets/slider/promo_slider.dart';
import 'package:mahar_dairy_farm/common/widgets/text/section_heading.dart';
import 'package:mahar_dairy_farm/user/screens/user_home_screen_widgets/widgets/dashboard_screen.dart';
import 'package:mahar_dairy_farm/user/screens/user_home_screen_widgets/widgets/quickaction_screen.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:provider/provider.dart';

class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  String? _search;
  String? _animalType;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AnimalProvider>().loadAnimals(publicOnly: true);
    });
  }

  Future<void> _searchAnimals() async {
    final searchController = TextEditingController(text: _search ?? '');
    final query = await showDialog<String>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Search approved animals'),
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
      publicOnly: true,
      search: _search,
      type: _animalType,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh:
            () => context.read<AnimalProvider>().loadAnimals(
              publicOnly: true,
              search: _search,
              type: _animalType,
              refresh: true,
            ),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              TCurvedEdge(
                child: TPrimaryHeaderContainer(
                  height: 480,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const HomeAppBar(),
                      const SizedBox(height: TSizes.spaceBtwItems),
                      TSearchContainer(
                        text:
                            _search == null
                                ? "Search animals..."
                                : "Search: $_search",
                        backgroundColor: TColors.white,
                        onTap: _searchAnimals,
                      ),
                      const SizedBox(height: TSizes.spaceBtwItems),
                      TSectionHeading(
                        title: "Features",
                        textColor: TColors.white,
                        showActionButton: false,
                        horizontalPadding: TSizes.md,
                      ),
                      const SizedBox(height: TSizes.spaceBtwItems),
                      TPromoSlider(
                        banners: [
                          "assets/buffalo/buffalo2.jpg",
                          "assets/cow/cow2.jpg",
                          "assets/buffalo/buffalo1.jpg",
                          "assets/cow/cow1.jpg",
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: TSizes.lg),
                child: Column(
                  children: [
                    const TSectionHeading(
                      title: "Animal Type",
                      showActionButton: false,
                    ),
                    DropdownButtonFormField<String?>(
                      value: _animalType,
                      decoration: const InputDecoration(
                        labelText: 'Filter listings',
                        prefixIcon: Icon(Icons.filter_list),
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All animals'),
                        ),
                        ...['Cow', 'Buffalo', 'Goat', 'Sheep'].map(
                          (type) => DropdownMenuItem<String?>(
                            value: type,
                            child: Text(type),
                          ),
                        ),
                      ],
                      onChanged: (type) async {
                        setState(() => _animalType = type);
                        await context.read<AnimalProvider>().loadAnimals(
                          publicOnly: true,
                          search: _search,
                          type: type,
                        );
                      },
                    ),
                    const SizedBox(height: TSizes.spaceBtwItems),
                    const TSectionHeading(
                      title: "Dashboard",
                      showActionButton: false,
                    ),
                    const SizedBox(height: TSizes.spaceBtwItems),
                    DashboardScreen(),
                    const SizedBox(height: TSizes.spaceBtwItems),
                    const TSectionHeading(
                      title: "Quick Action",
                      showActionButton: false,
                    ),
                    const SizedBox(height: TSizes.spaceBtwItems),
                    QuickActionScreen(onNavigate: widget.onNavigate),
                    const SizedBox(height: TSizes.spaceBtwItems),
                    const TSectionHeading(title: "Animals"),
                    Consumer<AnimalProvider>(
                      builder: (context, provider, _) {
                        if (provider.isLoading) {
                          return const Padding(
                            padding: EdgeInsets.all(TSizes.lg),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        if (provider.errorMessage != null) {
                          return Padding(
                            padding: const EdgeInsets.all(TSizes.md),
                            child: Column(
                              children: [
                                Text(provider.errorMessage!),
                                TextButton(
                                  onPressed:
                                      () => provider.loadAnimals(
                                        publicOnly: true,
                                        search: _search,
                                        type: _animalType,
                                      ),
                                  child: const Text('Try again'),
                                ),
                              ],
                            ),
                          );
                        }
                        if (provider.animals.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.all(TSizes.md),
                            child: Text(
                              _animalType == null
                                  ? 'No approved animals are available right now.'
                                  : 'No approved $_animalType listings are available right now.',
                            ),
                          );
                        }

                        return TListViewLayout(
                          itemCount: provider.animals.length,
                          itemBuilder: (context, index) {
                            final animal = provider.animals[index];
                            return ShortDetailAnimalCard(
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
                              aiPrice: animal.aiPrice,
                              aiHealth: animal.aiHealth,
                              auctionDuration: Duration(
                                days: int.tryParse(animal.auctionDuration) ?? 0,
                              ),
                            );
                          },
                        );
                      },
                    ),
                    const SizedBox(height: TSizes.spaceBtwSection),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
