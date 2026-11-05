import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:mahar_dairy_farm/animals/widgets/bid_card.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

class BidListBox extends StatefulWidget {
  const BidListBox({
    super.key,
    required this.animalId,
    required this.auctionEndAt,
  });

  final String animalId;
  final DateTime? auctionEndAt;

  @override
  State<BidListBox> createState() => _BidListBoxState();
}

class _BidListBoxState extends State<BidListBox> {
  final TextEditingController _amountController = TextEditingController();
  late Future<Map<String, dynamic>> _bidSummary;
  Timer? _countdownTimer;
  DateTime _now = DateTime.now();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _bidSummary = AnimalRepository.instance.getBidSummary(widget.animalId);
    if (widget.auctionEndAt != null) {
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _now = DateTime.now());
      });
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _amountController.dispose();
    super.dispose();
  }

  bool get _auctionEnded =>
      widget.auctionEndAt == null || !widget.auctionEndAt!.isAfter(_now);

  String _formatRemaining(Duration duration) {
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours.remainder(24));
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    if (duration > const Duration(hours: 24)) {
      return '${duration.inDays}d $hours:$minutes:$seconds';
    }
    return '${twoDigits(duration.inHours)}:$minutes:$seconds';
  }

  String _formatAmount(dynamic value) {
    final amount = num.tryParse(value?.toString() ?? '');
    if (amount == null) return '—';
    return amount == amount.roundToDouble()
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(2);
  }

  Future<void> _placeBid(num? minimumNextBid) async {
    if (_auctionEnded) return;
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
      _bidSummary = AnimalRepository.instance.getBidSummary(widget.animalId);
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
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _bidSummary,
      builder: (context, snapshot) {
        final summary = snapshot.data;
        final bids =
            (summary?['bids'] as List<dynamic>?)
                ?.whereType<Map<String, dynamic>>()
                .toList() ??
            const <Map<String, dynamic>>[];
        final minimumNextBid = num.tryParse(
          summary?['minimumNextBid']?.toString() ?? '',
        );
        final canBid =
            summary?['biddingAllowed'] == true &&
            !_auctionEnded &&
            !_isSubmitting;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _auctionEnded
                  ? 'Auction ended'
                  : widget.auctionEndAt == null
                  ? 'Auction end time unavailable'
                  : 'Auction ends in ${_formatRemaining(widget.auctionEndAt!.difference(_now))}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Current highest bid: Rs. ${summary?['currentHighestBid'] == null ? 'No bids yet' : _formatAmount(summary?['currentHighestBid'])}',
            ),
            Text(
              'Minimum next bid: Rs. ${_formatAmount(summary?['minimumNextBid'])}',
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _amountController,
                    enabled: canBid,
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
                  onPressed: canBid ? () => _placeBid(minimumNextBid) : null,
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
            Container(
              height: 250,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: TColors.primaryColor),
              ),
              child:
                  snapshot.hasError
                      ? Center(
                        child: Text(
                          'Could not load bids: ${snapshot.error}',
                          textAlign: TextAlign.center,
                        ),
                      )
                      : !snapshot.hasData
                      ? const Center(child: CircularProgressIndicator())
                      : bids.isEmpty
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
