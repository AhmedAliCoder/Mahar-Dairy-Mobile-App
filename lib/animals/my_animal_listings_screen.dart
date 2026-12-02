import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/animals/add_animal_screen.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/models/offline_animal_draft.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:mahar_dairy_farm/animals/shortdetail_animal_card.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/orders/models/order_model.dart';
import 'package:mahar_dairy_farm/orders/repositories/order_repository.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

typedef OwnedAnimalLoader = Future<List<AnimalModel>> Function();
typedef ListingBidSummaryLoader =
    Future<Map<String, dynamic>> Function(String animalId);
typedef ListingAuctionSettler =
    Future<OrderModel> Function(String animalId, {String? expectedBidId});
typedef OfflineAnimalDraftLoader = Future<List<OfflineAnimalDraft>> Function();

class MyAnimalListingsScreen extends StatefulWidget {
  const MyAnimalListingsScreen({
    super.key,
    this.loadAnimals,
    this.loadBidSummary,
    this.settleAuction,
    this.loadOfflineDrafts,
  });

  final OwnedAnimalLoader? loadAnimals;
  final ListingBidSummaryLoader? loadBidSummary;
  final ListingAuctionSettler? settleAuction;
  final OfflineAnimalDraftLoader? loadOfflineDrafts;

  @override
  State<MyAnimalListingsScreen> createState() => _MyAnimalListingsScreenState();
}

class _MyAnimalListingsScreenState extends State<MyAnimalListingsScreen> {
  late Future<List<AnimalModel>> _animals;
  late Future<List<OfflineAnimalDraft>> _offlineDrafts;
  final Map<String, Future<Map<String, dynamic>>> _bidSummaries = {};
  final Set<String> _sellingAnimalIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _animals =
        widget.loadAnimals?.call() ??
        AnimalRepository.instance.fetchAnimals(
          mine: true,
          publicOnly: false,
          limit: 100,
        );
    _offlineDrafts =
        widget.loadOfflineDrafts?.call() ??
        AnimalRepository.instance.getOfflineAnimalDrafts();
  }

  Future<void> _refresh() async {
    setState(() {
      _bidSummaries.clear();
      _load();
    });
    await Future.wait([_animals, _offlineDrafts]);
  }

  Future<Map<String, dynamic>> _loadBidSummary(String animalId) =>
      widget.loadBidSummary?.call(animalId) ??
      AnimalRepository.instance.getBidSummary(animalId);

  Future<OrderModel> _settleAuction(
    String animalId, {
    required String expectedBidId,
  }) =>
      widget.settleAuction?.call(animalId, expectedBidId: expectedBidId) ??
      OrderRepository.instance.settleAuction(
        animalId,
        expectedBidId: expectedBidId,
      );

  Future<Map<String, dynamic>> _bidSummaryFuture(String animalId) =>
      _bidSummaries.putIfAbsent(animalId, () => _loadBidSummary(animalId));

  Future<void> _editOfflineDraft(OfflineAnimalDraft draft) async {
    final animal = draft.animal;
    final fields = <String, TextEditingController>{
      'animalType': TextEditingController(text: animal.animalType),
      'breed': TextEditingController(text: animal.breed),
      'gender': TextEditingController(text: animal.gender),
      'age': TextEditingController(text: animal.age),
      'weight': TextEditingController(text: animal.weight),
      'city': TextEditingController(text: animal.city),
      'price': TextEditingController(text: animal.salePrice),
      'description': TextEditingController(text: animal.description),
    };
    try {
      final saved = await showDialog<bool>(
        context: context,
        builder:
            (dialogContext) => AlertDialog(
              title: const Text('Edit offline draft'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children:
                      fields.entries.map((entry) {
                        final label = switch (entry.key) {
                          'animalType' => 'Animal type',
                          'gender' => 'Gender',
                          'age' => 'Age',
                          'weight' => 'Weight',
                          'city' => 'City',
                          'price' => 'Listing price',
                          'description' => 'Description',
                          _ => 'Breed',
                        };
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: TextField(
                            controller: entry.value,
                            maxLines: entry.key == 'description' ? 3 : 1,
                            decoration: InputDecoration(labelText: label),
                          ),
                        );
                      }).toList(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Save draft'),
                ),
              ],
            ),
      );
      if (saved != true || !mounted) return;

      final updatedJson =
          animal.toJson()..addAll({
            for (final entry in fields.entries)
              if (entry.key != 'price') entry.key: entry.value.text.trim(),
            if (animal.saleType == 'fixed')
              'fixedPrice': fields['price']!.text.trim()
            else
              'startPrice': fields['price']!.text.trim(),
          });
      await AnimalRepository.instance.updateOfflineAnimalDraft(
        operationId: draft.operationId,
        animal: AnimalModel.fromJson(updatedJson),
        mainImage: draft.mainImageFile,
        extraImages: draft.extraImageFiles,
        video: draft.videoFile,
      );
      await _refresh();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update draft: $error')),
        );
      }
    } finally {
      for (final controller in fields.values) {
        controller.dispose();
      }
    }
  }

  Future<void> _retryOfflineDraft(OfflineAnimalDraft draft) async {
    try {
      final remaining = await AnimalRepository.instance.retryOfflineAnimalDraft(
        draft.operationId,
      );
      if (!mounted) return;
      await _refresh();
      if (!mounted) return;
      final remainingDrafts =
          await AnimalRepository.instance.getOfflineAnimalDrafts();
      if (!mounted) return;
      final matchingDrafts = remainingDrafts.where(
        (item) => item.operationId == draft.operationId,
      );
      final remainingDraft =
          matchingDrafts.isEmpty ? null : matchingDrafts.first;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            remainingDraft == null
                ? 'Listing was submitted and is awaiting server approval.'
                : remainingDraft.status == OfflineAnimalDraftStatus.failed
                ? 'Sync failed: ${remainingDraft.error}'
                : remaining == 0
                ? 'Draft is still waiting for server confirmation.'
                : 'Draft remains pending. Check connection and retry.',
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not sync draft: $error')));
      }
    }
  }

  Future<void> _deleteOfflineDraft(OfflineAnimalDraft draft) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Delete local draft?'),
            content: const Text(
              'This removes only the unsynchronized draft from this device.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Delete'),
              ),
            ],
          ),
    );
    if (confirmed != true) return;
    try {
      await AnimalRepository.instance.deleteOfflineAnimalDraft(
        draft.operationId,
      );
      await _refresh();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete draft: $error')),
        );
      }
    }
  }

  Widget _offlineDraftSection() => FutureBuilder<List<OfflineAnimalDraft>>(
    future: _offlineDrafts,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Padding(
          padding: const EdgeInsets.all(TSizes.defaultSpace),
          child: Text('Could not load local drafts: ${snapshot.error}'),
        );
      }
      final drafts = snapshot.data ?? const <OfflineAnimalDraft>[];
      if (drafts.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Text(
              'Saved on this device',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          for (final draft in drafts)
            Card(
              child: ListTile(
                leading: const Icon(Icons.cloud_upload_outlined),
                title: Text(
                  '${draft.animal.animalType} · ${draft.animal.breed}',
                ),
                subtitle: Text(
                  draft.status == OfflineAnimalDraftStatus.failed
                      ? 'Sync failed: ${draft.error}'
                      : 'Offline draft · not published',
                ),
                isThreeLine: draft.status == OfflineAnimalDraftStatus.failed,
                trailing: Wrap(
                  spacing: 0,
                  children: [
                    IconButton(
                      tooltip: 'Edit draft',
                      onPressed: () => _editOfflineDraft(draft),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Sync draft',
                      onPressed: () => _retryOfflineDraft(draft),
                      icon: const Icon(Icons.sync),
                    ),
                    IconButton(
                      tooltip: 'Delete local draft',
                      onPressed: () => _deleteOfflineDraft(draft),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );

  bool _isActiveAuction(AnimalModel animal) =>
      animal.saleType == 'auction' &&
      animal.status == 'approved' &&
      animal.auctionEndDateTime != null &&
      animal.auctionEndDateTime!.isAfter(DateTime.now());

  String _formatPrice(num amount) =>
      'Rs. ${NumberFormat('#,##0.##', 'en_US').format(amount)}';

  String _formatRemaining(DateTime endAt) {
    final remaining = endAt.difference(DateTime.now());
    if (remaining <= Duration.zero) return 'Auction ended';
    final days = remaining.inDays;
    final hours = remaining.inHours % 24;
    final minutes = remaining.inMinutes % 60;
    if (days > 0) return '$days days, $hours hours remaining';
    if (remaining.inHours > 0) {
      return '${remaining.inHours} hours, $minutes minutes remaining';
    }
    return '${remaining.inMinutes} minutes remaining';
  }

  Future<void> _sellToHighestBidder(AnimalModel animal) async {
    if (_sellingAnimalIds.contains(animal.id)) return;
    setState(() => _sellingAnimalIds.add(animal.id));
    try {
      final summary = await _loadBidSummary(animal.id);
      if (!mounted) return;
      if (summary['biddingAllowed'] != true) {
        throw Exception('This auction is no longer active.');
      }
      final bids = List<Map<String, dynamic>>.from(summary['bids'] ?? const []);
      if (bids.isEmpty) {
        throw Exception('There are no valid bids to sell this animal.');
      }
      final highestBid = bids.first;
      final bidId = highestBid['id']?.toString() ?? '';
      final amount = num.tryParse(highestBid['amount']?.toString() ?? '');
      final bidderName =
          highestBid['bidderName']?.toString().trim().isNotEmpty == true
              ? highestBid['bidderName'].toString()
              : 'Bidder';
      final bidCount =
          int.tryParse(summary['bidCount']?.toString() ?? '') ?? bids.length;
      final endAt =
          DateTime.tryParse(summary['auctionEndAt']?.toString() ?? '') ??
          animal.auctionEndDateTime;
      if (bidId.isEmpty || amount == null || amount <= 0 || endAt == null) {
        throw Exception(
          'The latest valid auction result could not be verified.',
        );
      }
      if (endAt.isBefore(DateTime.now()) || !summary['biddingAllowed']) {
        throw Exception('This auction is no longer active.');
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder:
            (dialogContext) => AlertDialog(
              title: const Text('Confirm Early Sale'),
              content: Text(
                'Are you sure you want to sell this animal to the current '
                'highest bidder before the auction ends?\n\n'
                'Animal: ${animal.animalType} - ${animal.breed}\n'
                'Auction starting price: '
                '${_formatPrice(num.tryParse(animal.startPrice) ?? 0)}\n'
                'Highest bidder: $bidderName\n'
                'Highest bid: ${_formatPrice(amount)}\n'
                'Number of bids: $bidCount\n'
                'Remaining time: ${_formatRemaining(endAt)}\n'
                'Final sale amount: ${_formatPrice(amount)}',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Confirm Early Sale'),
                ),
              ],
            ),
      );
      if (confirmed != true || !mounted) return;

      final order = await _settleAuction(animal.id, expectedBidId: bidId);
      if (order.id.isEmpty) {
        throw Exception('The winning auction order could not be identified.');
      }
      _bidSummaries.remove(animal.id);
      await _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Auction closed. $bidderName is awaiting payment for '
              '${_formatPrice(amount)}.',
            ),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sellingAnimalIds.remove(animal.id));
      }
    }
  }

  Widget _earlySaleAction(AnimalModel animal) {
    if (!_isActiveAuction(animal) || animal.bidCount == 0) {
      return const SizedBox.shrink();
    }
    return FutureBuilder<Map<String, dynamic>>(
      future: _bidSummaryFuture(animal.id),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return TextButton.icon(
            onPressed: () => setState(() => _bidSummaries.remove(animal.id)),
            icon: const Icon(Icons.refresh),
            label: const Text('Could not check bids. Retry.'),
          );
        }
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(),
          );
        }
        final summary = snapshot.data!;
        final bids = List<Map<String, dynamic>>.from(
          summary['bids'] ?? const [],
        );
        if (summary['biddingAllowed'] != true || bids.isEmpty) {
          return const SizedBox.shrink();
        }
        final isSelling = _sellingAnimalIds.contains(animal.id);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isSelling ? null : () => _sellToHighestBidder(animal),
              icon:
                  isSelling
                      ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : const Icon(Icons.handshake_outlined),
              label: const Text('Sell to Highest Bidder'),
            ),
          ),
        );
      },
    );
  }

  String _listingStatus(AnimalModel animal) {
    if (animal.status == 'reserved') {
      if (animal.latestPaymentStatus == 'failed') return 'Payment Failed';
      if (animal.latestPaymentStatus == 'expired') return 'Payment Expired';
      return 'Awaiting Winner Payment';
    }
    if (animal.status == 'sold') return 'Sold';
    if (_isActiveAuction(animal)) {
      return animal.bidCount > 0 ? 'Early Sale Available' : 'Active Auction';
    }
    if (animal.status == 'closed') return 'Auction Closed';
    return animal.status.toUpperCase();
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
                _offlineDraftSection(),
                const SizedBox(height: 220),
                const Center(child: CircularProgressIndicator()),
              ],
            );
          }
          if (snapshot.hasError) {
            return ListView(
              padding: const EdgeInsets.all(TSizes.defaultSpace),
              children: [
                _offlineDraftSection(),
                Text('Could not load your listings: ${snapshot.error}'),
                TextButton(onPressed: _refresh, child: const Text('Try again')),
              ],
            );
          }
          final animals = snapshot.data ?? const <AnimalModel>[];
          return ListView(
            padding: const EdgeInsets.all(TSizes.md),
            children: [
              _offlineDraftSection(),
              if (animals.isEmpty) ...[
                const SizedBox(height: 150),
                const Center(
                  child: Text(
                    'You have no server-submitted animal listings yet.',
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
                          'Listing status: ${_listingStatus(animal)}',
                        ),
                      ),
                      _earlySaleAction(animal),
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
