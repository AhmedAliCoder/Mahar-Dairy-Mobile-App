import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:mahar_dairy_farm/animals/widgets/auction_countdown.dart';
import 'package:mahar_dairy_farm/animals/widgets/bid_card.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

class BidListBox extends StatefulWidget {
  const BidListBox({super.key, required this.animalId, this.auctionEndAt});

  final String animalId;
  final DateTime? auctionEndAt;

  @override
  State<BidListBox> createState() => _BidListBoxState();
}

class _BidListBoxState extends State<BidListBox> {
  final TextEditingController _amountController = TextEditingController();
  final NumberFormat _priceFormat = NumberFormat('#,##0.##', 'en_US');
  late Future<Map<String, dynamic>> _snapshot;
  Timer? _refreshTimer;
  Timer? _countdownTimer;
  DateTime? _auctionEndAt;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _snapshot = AnimalRepository.instance.getBidSnapshot(widget.animalId);
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _loadSnapshot(silent: true);
    });
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (_isAuctionEnded(_auctionEndAt)) _countdownTimer?.cancel();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _countdownTimer?.cancel();
    _amountController.dispose();
    super.dispose();
  }

  void _loadSnapshot({bool silent = false}) {
    final nextSnapshot = AnimalRepository.instance.getBidSnapshot(
      widget.animalId,
    );
    if (!silent) {
      setState(() => _snapshot = nextSnapshot);
    } else {
      _snapshot = nextSnapshot;
      nextSnapshot.then<void>(
        (snapshot) {
          if (!mounted) return;
          final value = snapshot['auctionEndAt'];
          setState(() {
            _auctionEndAt =
                value is String
                    ? DateTime.tryParse(value)
                    : widget.auctionEndAt;
          });
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!mounted) return;
          setState(() => _snapshot = Future.error(error, stackTrace));
        },
      );
    }
  }

  DateTime? _getEndAt(Map<String, dynamic>? snapshot) {
    final value = snapshot?['auctionEndAt'];
    if (value is String) return DateTime.tryParse(value);
    return _auctionEndAt ?? widget.auctionEndAt;
  }

  bool _isAuctionEnded(DateTime? endAt) =>
      endAt != null && !endAt.isAfter(DateTime.now());

  String _formattedPrice(num value) => _priceFormat.format(value);

  Future<void> _placeBid({
    required num minimumBid,
    required DateTime? endAt,
    num? suggestedBid,
  }) async {
    if (_isAuctionEnded(endAt)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('This auction has ended.')));
      return;
    }

    final num? amount;
    if (suggestedBid != null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder:
            (dialogContext) => AlertDialog(
              title: const Text('Confirm your bid'),
              content: Text(
                'Place a bid of PKR ${_formattedPrice(suggestedBid)}?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Confirm bid'),
                ),
              ],
            ),
      );
      if (!mounted) return;
      if (confirmed != true) return;
      amount = suggestedBid;
    } else {
      final input = _amountController.text.trim().replaceAll(',', '');
      amount =
          RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(input)
              ? num.tryParse(input)
              : null;
      if (amount == null || amount <= 0 || amount >= 1000000000000) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a valid bid amount.')),
        );
        return;
      }
    }

    if (amount < minimumBid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Your bid must be at least PKR ${_formattedPrice(minimumBid)}.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await AnimalRepository.instance.placeBid(
        animalId: widget.animalId,
        amount: amount,
      );
      _amountController.clear();
      _loadSnapshot();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Your bid was placed.')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
        _loadSnapshot();
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _snapshot,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              children: [
                Text('Could not load bids: ${snapshot.error}'),
                TextButton(
                  onPressed: _loadSnapshot,
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = snapshot.data!;
        final bids = List<Map<String, dynamic>>.from(data['bids'] ?? []);
        final highestBid = (data['highestBid'] as num?) ?? 0;
        final minimumBid = (data['minimumBid'] as num?) ?? highestBid;
        final endAt = _getEndAt(data);
        final isEnded = _isAuctionEnded(endAt);
        _auctionEndAt = endAt;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Current highest bid: PKR ${_formattedPrice(highestBid)}',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text('Minimum next bid: PKR ${_formattedPrice(minimumBid)}'),
            if (endAt != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Text('Remaining: '),
                  AuctionCountdown(endAt: endAt),
                ],
              ),
            ],
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed:
                  _isSubmitting || isEnded
                      ? null
                      : () => _placeBid(
                        minimumBid: minimumBid,
                        endAt: endAt,
                        suggestedBid: minimumBid,
                      ),
              icon: const Icon(Icons.gavel),
              label: Text('Bid PKR ${_formattedPrice(minimumBid)}'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    enabled: !isEnded && !_isSubmitting,
                    decoration: const InputDecoration(
                      labelText: 'Enter a higher custom bid',
                      prefixText: 'PKR ',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed:
                      _isSubmitting || isEnded
                          ? null
                          : () =>
                              _placeBid(minimumBid: minimumBid, endAt: endAt),
                  child:
                      _isSubmitting
                          ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                          : const Text('Place bid'),
                ),
              ],
            ),
            if (isEnded)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Auction Ended',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Container(
              height: 250,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: TColors.primaryColor),
              ),
              child:
                  bids.isEmpty
                      ? const Center(child: Text('No bids yet.'))
                      : ListView.builder(
                        padding: EdgeInsets.zero,
                        itemCount: bids.length,
                        itemBuilder: (context, index) {
                          final bid = bids[index];
                          return BidItem(
                            name: bid['bidderName']?.toString() ?? 'Bidder',
                            amount: bid['amount']?.toString() ?? '',
                          );
                        },
                      ),
            ),
          ],
        );
      },
    );
  }
}
