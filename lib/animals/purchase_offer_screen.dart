import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/animals/widgets/animal_network_image.dart';
import 'package:mahar_dairy_farm/animals/providers/animal_provider.dart';
import 'package:mahar_dairy_farm/notifications/repositories/purchase_offer_repository.dart';
import 'package:mahar_dairy_farm/authentication/user/providers/user_provider.dart';
import 'package:provider/provider.dart';

class PurchaseOfferScreen extends StatefulWidget {
  const PurchaseOfferScreen({super.key, required this.offerId});

  final String offerId;

  @override
  State<PurchaseOfferScreen> createState() => _PurchaseOfferScreenState();
}

class _PurchaseOfferScreenState extends State<PurchaseOfferScreen> {
  late Future<Map<String, dynamic>> _offerFuture;
  final NumberFormat _priceFormat = NumberFormat('#,##0.##', 'en_US');
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _offerFuture = PurchaseOfferRepository.instance.getOffer(widget.offerId);
  }

  Future<void> _runAction(
    Future<Map<String, dynamic>> Function() action,
    String successMessage,
  ) async {
    setState(() => _isUpdating = true);
    try {
      final result = await action();
      if (!mounted) return;
      setState(() => _offerFuture = Future.value(result));
      if (result['status'] == 'completed' &&
          context.read<UserProvider>().user.role.toLowerCase() == 'admin') {
        await context.read<AnimalProvider>().loadAnimals(
          publicOnly: false,
          status: 'pending',
          refresh: true,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<bool> _confirmAction(String title, String message) async =>
      await showDialog<bool>(
        context: context,
        builder:
            (dialogContext) => AlertDialog(
              title: Text(title),
              content: Text(message),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Confirm'),
                ),
              ],
            ),
      ) ??
      false;

  Widget _animalDetails(Map<String, dynamic> animal) {
    final details = <String, String>{
      'Breed': animal['breed']?.toString() ?? '',
      'Type': animal['animalType']?.toString() ?? '',
      'Gender': animal['gender']?.toString() ?? '',
      'Age': animal['age']?.toString() ?? '',
      'Weight': animal['weight']?.toString() ?? '',
      'Color': animal['color']?.toString() ?? '',
      'Health': animal['health']?.toString() ?? '',
      'Vaccination': animal['vaccinationStatus']?.toString() ?? '',
      'Vaccination details': animal['vaccinationDetails']?.toString() ?? '',
      'Milk': animal['milk']?.toString() ?? '',
      'Lactation': animal['lactation']?.toString() ?? '',
      'Breeding information': animal['breedingInfo']?.toString() ?? '',
      'Location': [
        animal['area']?.toString() ?? '',
        animal['city']?.toString() ?? '',
      ].where((part) => part.isNotEmpty).join(', '),
      'Description': animal['description']?.toString() ?? '',
      'Seller': animal['sellerName']?.toString() ?? '',
    };
    final calves = List<Map<String, dynamic>>.from(
      animal['calves'] ?? const [],
    );
    final images = <String>[
      if ((animal['mainImage']?.toString() ?? '').isNotEmpty)
        animal['mainImage'].toString(),
      ...List<String>.from(animal['extraImages'] ?? const []),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (images.isNotEmpty)
          SizedBox(
            height: 190,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: images.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder:
                  (context, index) => ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AnimalNetworkImage(
                      url: images[index],
                      width: 250,
                      fit: BoxFit.cover,
                      errorBuilder:
                          (_, __, ___) => const SizedBox(
                            width: 250,
                            child: Center(child: Icon(Icons.broken_image)),
                          ),
                    ),
                  ),
            ),
          ),
        const SizedBox(height: 12),
        ...details.entries
            .where((entry) => entry.value.isNotEmpty)
            .map(
              (entry) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text('${entry.key}: ${entry.value}'),
              ),
            ),
        if (calves.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text('Calves', style: TextStyle(fontWeight: FontWeight.bold)),
          ...calves.asMap().entries.map((entry) {
            final calf = entry.value;
            return Text(
              'Calf ${entry.key + 1}: ${calf['gender'] ?? ''}, '
              '${calf['age'] ?? ''}, ${calf['weight'] ?? ''}, '
              '${calf['health'] ?? ''}',
            );
          }),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin =
        context.watch<UserProvider>().user.role.toLowerCase() == 'admin';
    return Scaffold(
      appBar: const TAppBar(showBackArrow: true, title: 'Purchase offer'),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _offerFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Could not load offer: ${snapshot.error ?? 'Unknown error'}',
                  ),
                  TextButton(
                    onPressed:
                        () => setState(
                          () =>
                              _offerFuture = PurchaseOfferRepository.instance
                                  .getOffer(widget.offerId),
                        ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final offer = snapshot.data!;
          final animal = Map<String, dynamic>.from(
            offer['animal'] as Map? ?? const {},
          );
          final status = offer['status']?.toString() ?? 'pending';
          final price = (offer['askingPrice'] as num?) ?? 0;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: const Color(0xFFE8F5E9),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Listed asking price: PKR ${_priceFormat.format(price)}',
                        style: const TextStyle(
                          color: Color(0xFF14532D),
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('Offer status: ${status.toUpperCase()}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _animalDetails(animal),
              const SizedBox(height: 16),
              if (!isAdmin && status == 'pending') ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed:
                            _isUpdating
                                ? null
                                : () async {
                                  if (await _confirmAction(
                                    'Reject offer?',
                                    'The Admin will be notified that you rejected this offer.',
                                  )) {
                                    _runAction(
                                      () => PurchaseOfferRepository.instance
                                          .respond(widget.offerId, 'reject'),
                                      'Offer rejected.',
                                    );
                                  }
                                },
                        child: const Text('Reject Offer'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed:
                            _isUpdating
                                ? null
                                : () async {
                                  if (await _confirmAction(
                                    'Accept offer?',
                                    'This records your acceptance only. It does not complete payment or the purchase.',
                                  )) {
                                    _runAction(
                                      () => PurchaseOfferRepository.instance
                                          .respond(widget.offerId, 'accept'),
                                      'Offer accepted. The Admin has been notified.',
                                    );
                                  }
                                },
                        child: const Text('Accept Offer'),
                      ),
                    ),
                  ],
                ),
              ],
              if (isAdmin && status == 'accepted') ...[
                const Text(
                  'The seller accepted. Confirming records the purchase separately from payment.',
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed:
                      _isUpdating
                          ? null
                          : () async {
                            if (await _confirmAction(
                              'Confirm purchase?',
                              'This will mark the animal as sold and record the transaction. Payment is handled separately.',
                            )) {
                              _runAction(
                                () => PurchaseOfferRepository.instance.confirm(
                                  widget.offerId,
                                ),
                                'Purchase confirmed and recorded.',
                              );
                            }
                          },
                  child: const Text('Confirm Purchase'),
                ),
              ],
              if (!isAdmin && status == 'accepted')
                const Text(
                  'You accepted this offer. The Admin must confirm the purchase separately.',
                ),
              if (status == 'completed')
                const Text(
                  'The purchase was confirmed. Payment is handled separately.',
                ),
              if (status == 'rejected')
                const Text(
                  'The seller rejected this offer. The animal remains pending review.',
                ),
              if (status == 'cancelled')
                const Text(
                  'This offer was cancelled because the animal listing was moderated.',
                ),
              if (_isUpdating)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          );
        },
      ),
    );
  }
}
