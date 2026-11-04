import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/add_animal_screen.dart';
import 'package:mahar_dairy_farm/animals/purchase_offer_screen.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/widgets/animal_network_image.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/chat_detail_screen.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/repositories/chat_repository.dart';
import 'package:mahar_dairy_farm/animals/providers/animal_provider.dart';
import 'package:mahar_dairy_farm/animals/shortdetail_animal_card.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/costom_shape/container/search_container.dart';
import 'package:mahar_dairy_farm/common/widgets/icon/notification_icon.dart';
import 'package:mahar_dairy_farm/user/screens/notification/notification_screen.dart';
import 'package:mahar_dairy_farm/notifications/repositories/purchase_offer_repository.dart';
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
                              aiPrice: animal.aiPrice,
                              aiHealth: animal.aiHealth,
                              auctionDuration: Duration(
                                days: int.tryParse(animal.auctionDuration) ?? 0,
                              ),
                            ),
                            if (animal.status == 'pending')
                              Wrap(
                                spacing: TSizes.sm,
                                runSpacing: TSizes.sm,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed:
                                        isModerating
                                            ? null
                                            : () =>
                                                _moderate(animal.id, 'dismiss'),
                                    icon: const Icon(Icons.close),
                                    label: const Text('Dismiss'),
                                  ),
                                  ElevatedButton.icon(
                                    onPressed:
                                        isModerating
                                            ? null
                                            : () =>
                                                _moderate(animal.id, 'approve'),
                                    icon:
                                        isModerating
                                            ? const SizedBox(
                                              height: 18,
                                              width: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                            : const Icon(Icons.check),
                                    label: const Text('Approve'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed:
                                        isModerating
                                            ? null
                                            : () => _buy(animal),
                                    icon: const Icon(
                                      Icons.shopping_bag_outlined,
                                    ),
                                    label: const Text('Buy'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed:
                                        isModerating
                                            ? null
                                            : () => _openSellerChat(animal.id),
                                    icon: const Icon(Icons.chat_outlined),
                                    label: const Text('Chat'),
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
    final isApproval = action == 'approve';
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: Text(isApproval ? 'Approve animal?' : 'Dismiss animal?'),
            content: Text(
              isApproval
                  ? 'This listing will be published for buyers.'
                  : 'This animal submission will be rejected and the seller will be notified.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(isApproval ? 'Approve' : 'Dismiss'),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return;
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
                : 'Animal submission dismissed.',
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

  Future<void> _buy(AnimalModel animal) async {
    final askingPrice =
        animal.saleType == 'fixed' ? animal.fixedPrice : animal.startPrice;
    final images = [
      if (animal.mainImage.isNotEmpty) animal.mainImage,
      ...animal.extraImages,
    ];
    final details = <String, String>{
      'Type': animal.animalType,
      'Breed': animal.breed,
      'Gender': animal.gender,
      'Age': animal.age,
      'Color': animal.color,
      'Weight': animal.weight,
      'Health': animal.health,
      'Vaccination status': animal.vaccinationStatus,
      'Vaccination details': animal.vaccinationDetails,
      'Milk': animal.milk,
      'Lactation': animal.lactation,
      'Breeding information': animal.breedingInfo,
      'Location': [
        animal.area,
        animal.city,
      ].where((part) => part.isNotEmpty).join(', '),
      'Description': animal.description,
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Send purchase offer?'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (images.isNotEmpty)
                    SizedBox(
                      height: 150,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: images.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder:
                            (context, index) => ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: AnimalNetworkImage(
                                url: images[index],
                                height: 150,
                                width: 220,
                                fit: BoxFit.cover,
                                errorBuilder:
                                    (_, __, ___) => const SizedBox(
                                      width: 220,
                                      child: Center(
                                        child: Icon(Icons.broken_image),
                                      ),
                                    ),
                              ),
                            ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  ...details.entries
                      .where((entry) => entry.value.isNotEmpty)
                      .map((entry) => Text('${entry.key}: ${entry.value}')),
                  const SizedBox(height: 8),
                  Text(
                    'Listed asking price: PKR $askingPrice',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'The seller must accept this offer. This will not complete a purchase or payment.',
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Send offer'),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _moderatingAnimalIds.add(animal.id));
    try {
      final offer = await PurchaseOfferRepository.instance.createForAnimal(
        animal.id,
      );
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PurchaseOfferScreen(offerId: offer['id'].toString()),
        ),
      );
      if (mounted) {
        await context.read<AnimalProvider>().loadAnimals(
          publicOnly: false,
          status: 'pending',
          search: _search,
          refresh: true,
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _moderatingAnimalIds.remove(animal.id));
    }
  }

  Future<void> _openSellerChat(String animalId) async {
    try {
      final conversation = await ChatRepository.instance.startConversation(
        animalId: animalId,
      );
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatDetailScreen(conversation: conversation),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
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
