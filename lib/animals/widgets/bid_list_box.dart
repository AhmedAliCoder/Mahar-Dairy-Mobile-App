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
    this.onAuctionEnd,
  });

  final String animalId;
  final DateTime? auctionEndAt;
  final VoidCallback? onAuctionEnd;

  @override
  State<BidListBox> createState() => _BidListBoxState();
}

class _BidListBoxState extends State<BidListBox> {
  Future<List<Map<String, dynamic>>> _bids = Future.value(const []);
  num? _minimumNextBid;
  num? _currentHighestBid;
  bool _isSnapshotLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSnapshot();
  }

  Future<void> _loadSnapshot() async {
    try {
      final snapshot = await AnimalRepository.instance.getBidSummary(
        widget.animalId,
      );
      if (!mounted) return;
      setState(() {
        _currentHighestBid = num.tryParse(
          snapshot['currentHighestBid']?.toString() ?? '',
        );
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
        if (_isSnapshotLoading)
          const LinearProgressIndicator()
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              'Current highest bid: ${_currentHighestBid == null ? 'No bids yet' : 'PKR ${_formatAmount(_currentHighestBid!)}'}'
              '${_minimumNextBid == null ? '' : '\nMinimum next bid: PKR ${_formatAmount(_minimumNextBid!)}'}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        if (widget.auctionEndAt != null)
          Row(
            children: [
              const Text('Remaining time: '),
              AuctionCountdown(
                endAt: widget.auctionEndAt,
                onEnded: widget.onAuctionEnd,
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
