import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:mahar_dairy_farm/animals/widgets/auction_countdown.dart';
import 'package:mahar_dairy_farm/animals/widgets/bid_card.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

class BidListBox extends StatefulWidget {
  const BidListBox({
    super.key,
    required this.animalId,
    this.auctionEndAt,
  });

  final String animalId;
  final DateTime? auctionEndAt;

  @override
  State<BidListBox> createState() => _BidListBoxState();
}

class _BidListBoxState extends State<BidListBox> {
  final TextEditingController _amountController = TextEditingController();
  Future<List<Map<String, dynamic>>> _bids = Future.value(const []);
  num? _minimumNextBid;
  bool _isSnapshotLoading = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadSnapshot();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _placeBid() async {
    final input = _amountController.text.trim();
    final amount =
        RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(input)
            ? num.tryParse(input)
            : null;
    if (amount == null || amount <= 0 || amount >= 1000000000000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid bid amount.')),
      );
      return;
    }
    final minimumNextBid = _minimumNextBid;
    if (minimumNextBid != null && amount < minimumNextBid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'The minimum next bid is Rs. ${_formatAmount(minimumNextBid)}.',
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
      await _loadSnapshot();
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
        await _loadSnapshot();
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _loadSnapshot() async {
    try {
      final snapshot = await AnimalRepository.instance.getBidSummary(
        widget.animalId,
      );
      if (!mounted) return;
      setState(() {
        _minimumNextBid = num.tryParse(
          snapshot['minimumNextBid']?.toString() ?? '',
        );
        _bids = Future.value(
          List<Map<String, dynamic>>.from(snapshot['bids'] ?? const []),
        );
        _isSnapshotLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _bids = Future.error(error);
        _isSnapshotLoading = false;
      });
    }
  }

  String _formatAmount(num amount) => NumberFormat('#,##0.##').format(amount);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Your bid',
                  prefixText: 'Rs. ',
                ),
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: _isSubmitting ? null : _placeBid,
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
        const SizedBox(height: 12),
        if (widget.auctionEndAt != null)
          Row(
            children: [
              const Text('Auction ends in: '),
              AuctionCountdown(endAt: widget.auctionEndAt),
            ],
          ),
        if (_isSnapshotLoading)
          const LinearProgressIndicator()
        else if (_minimumNextBid != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Minimum next bid: PKR ${_formatAmount(_minimumNextBid!)}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        Container(
          height: 250,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: TColors.primaryColor),
          ),
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _bids,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Could not load bids: ${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.data!.isEmpty) {
                return const Center(child: Text('No bids yet.'));
              }
              return ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: snapshot.data!.length,
                itemBuilder: (context, index) {
                  final bid = snapshot.data![index];
                  return BidItem(
                    name: bid['bidderName']?.toString() ?? 'Bidder',
                    amount: bid['amount']?.toString() ?? '',
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
