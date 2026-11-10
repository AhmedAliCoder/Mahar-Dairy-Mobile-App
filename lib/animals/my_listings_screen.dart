import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/animals/cattle_detail_screen.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:mahar_dairy_farm/animals/widgets/animal_network_image.dart';
import 'package:mahar_dairy_farm/animals/widgets/auction_countdown.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({super.key});

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen> {
  late Future<List<AnimalModel>> _listings = _loadListings();
  final NumberFormat _priceFormat = NumberFormat('#,##0.##', 'en_US');
  bool _isDeleting = false;

  Future<List<AnimalModel>> _loadListings() =>
      AnimalRepository.instance.fetchAnimals(mine: true);

  void _refresh() {
    setState(() => _listings = _loadListings());
  }

  String _status(AnimalModel animal) {
    switch (animal.status) {
      case 'pending':
        return 'Pending';
      case 'rejected':
        return 'Rejected';
      case 'sold':
        return 'Sold';
      case 'closed':
        return 'Expired';
      case 'approved':
        if (animal.saleType == 'auction' &&
            animal.auctionEndDateTime?.isAfter(DateTime.now()) == false) {
          return 'Expired';
        }
        return animal.saleType == 'auction' ? 'Live' : 'Approved';
      default:
        return animal.status.isEmpty
            ? 'Pending'
            : '${animal.status[0].toUpperCase()}${animal.status.substring(1)}';
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Live':
        return TColors.primaryColor;
      case 'Sold':
        return Colors.blueGrey;
      case 'Rejected':
      case 'Expired':
        return Colors.red.shade700;
      default:
        return Colors.orange.shade800;
    }
  }

  Future<void> _deleteListing(AnimalModel animal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Delete listing?'),
            content: Text(
              'Delete ${animal.animalType} (${animal.breed})? '
              'Listings with bids are archived so their bidding history is preserved.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete Listing'),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await AnimalRepository.instance.deleteAnimal(animal.id);
      if (!mounted) return;
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Listing deleted or safely archived.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  Widget _listingCard(AnimalModel animal) {
    final status = _status(animal);
    final isAuction = animal.saleType == 'auction';
    final priceLabel = isAuction ? 'Starting price' : 'Asking price';
    final listingPrice = num.tryParse(animal.salePrice) ?? 0;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          final deleted = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => CattleDetailScreen(animal: animal),
            ),
          );
          if (deleted == true && mounted) _refresh();
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 82,
                  height: 82,
                  child:
                      animal.mainImage.isEmpty
                          ? const ColoredBox(
                            color: Color(0xFFE8F5E9),
                            child: Icon(Icons.pets, color: Color(0xFF198754)),
                          )
                          : AnimalNetworkImage(
                            url: animal.mainImage,
                            width: 82,
                            height: 82,
                          ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${animal.animalType} · ${animal.breed}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$priceLabel: PKR ${_priceFormat.format(listingPrice)}',
                    ),
                    Text(
                      'Highest bid: ${animal.currentHighestBid == null ? 'No bids' : 'PKR ${_priceFormat.format(animal.currentHighestBid)}'}',
                    ),
                    if (isAuction && animal.auctionEndDateTime != null)
                      Row(
                        children: [
                          const Text('Remaining: '),
                          AuctionCountdown(
                            endAt: animal.auctionEndDateTime,
                            onEnded: () {
                              if (mounted) setState(() {});
                            },
                          ),
                        ],
                      ),
                    const SizedBox(height: 6),
                    Text(
                      status,
                      style: TextStyle(
                        color: _statusColor(status),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete listing',
                onPressed:
                    animal.status == 'sold' || _isDeleting
                        ? null
                        : () => _deleteListing(animal),
                icon:
                    _isDeleting
                        ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : const Icon(Icons.delete_outline),
                color: Colors.red.shade700,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TAppBar(title: 'My Listings', showBackArrow: true),
      body: FutureBuilder<List<AnimalModel>>(
        future: _listings,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Could not load your listings: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    TextButton(onPressed: _refresh, child: const Text('Retry')),
                  ],
                ),
              ),
            );
          }
          final animals = snapshot.data ?? const <AnimalModel>[];
          return RefreshIndicator(
            onRefresh: () async => _refresh(),
            child:
                animals.isEmpty
                    ? ListView(
                      children: const [
                        SizedBox(height: 180),
                        Center(
                          child: Text('You have not listed any animals yet.'),
                        ),
                      ],
                    )
                    : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(top: 8, bottom: 24),
                      itemCount: animals.length,
                      itemBuilder:
                          (context, index) => _listingCard(animals[index]),
                    ),
          );
        },
      ),
    );
  }
}
