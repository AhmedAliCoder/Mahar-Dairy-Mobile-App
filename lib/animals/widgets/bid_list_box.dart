import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:mahar_dairy_farm/animals/widgets/auction_countdown.dart';
import 'package:mahar_dairy_farm/animals/widgets/bid_card.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

typedef BidSummaryLoader =
    Future<Map<String, dynamic>> Function(String animalId);
typedef BidSubmission = Future<void> Function(String animalId, num amount);

class BidListBox extends StatefulWidget {
  const BidListBox({
    super.key,
    required this.animalId,
    this.auctionEndAt,
    this.isSeller = false,
    this.canSell = false,
    this.isSellLoading = false,
    this.onSell,
    this.loadSummary,
    this.submitBid,
  });

  final String animalId;
  final DateTime? auctionEndAt;
  final bool isSeller;
  final bool canSell;
  final bool isSellLoading;
  final VoidCallback? onSell;
  final BidSummaryLoader? loadSummary;
  final BidSubmission? submitBid;

  @override
  State<BidListBox> createState() => _BidListBoxState();
}

class _BidListBoxState extends State<BidListBox> {
  final TextEditingController _amountController = TextEditingController();
  Timer? _snapshotRefreshTimer;
  Future<List<Map<String, dynamic>>> _bids = Future.value(const []);
  num? _currentHighestBid;
  num? _minimumNextBid;
  bool _biddingAllowed = false;
  bool _isSnapshotLoading = true;
  bool _isRefreshing = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadSnapshot();
    _snapshotRefreshTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_loadSnapshot()),
    );
  }

  @override
  void dispose() {
    _snapshotRefreshTimer?.cancel();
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
    final currentHighestBid = _currentHighestBid;
    if (currentHighestBid != null && amount <= currentHighestBid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Your bid must be greater than the current highest bid of '
            'Rs. ${_formatAmount(currentHighestBid)}.',
          ),
        ),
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

    await _submitBid(amount);
  }

  Future<void> _submitBid(num amount) async {
    setState(() => _isSubmitting = true);
    try {
      final submit = widget.submitBid;
      if (submit != null) {
        await submit(widget.animalId, amount);
      } else {
        await AnimalRepository.instance.placeBid(
          animalId: widget.animalId,
          amount: amount,
        );
      }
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
    if (_isRefreshing) return;
    _isRefreshing = true;
    try {
      final load = widget.loadSummary;
      final snapshot =
          load != null
              ? await load(widget.animalId)
              : await AnimalRepository.instance.getBidSummary(widget.animalId);
      if (!mounted) return;
      setState(() {
        _currentHighestBid = num.tryParse(
          snapshot['currentHighestBid']?.toString() ?? '',
        );
        _minimumNextBid = num.tryParse(
          snapshot['minimumNextBid']?.toString() ?? '',
        );
        _biddingAllowed = snapshot['biddingAllowed'] == true;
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
    } finally {
      _isRefreshing = false;
    }
  }

  String _formatAmount(num amount) => NumberFormat('#,##0.##').format(amount);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_currentHighestBid == null)
          const Text('Current highest bid: No bids yet.')
        else
          Text(
            'Current highest bid: Rs. ${_formatAmount(_currentHighestBid!)}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        if (!widget.isSeller) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _amountController,
                  enabled: _biddingAllowed && !_isSubmitting,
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
                onPressed: _biddingAllowed && !_isSubmitting ? _placeBid : null,
                child:
                    _isSubmitting
                        ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : Padding(
                          padding: const EdgeInsets.only(left: 8.0, right: 8.0),
                          child: const Text('Place bid'),
                        ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Your bid must be equal to or higher than the suggested next bid.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed:
                  _biddingAllowed && !_isSubmitting && _minimumNextBid != null
                      ? () => _submitBid(_minimumNextBid!)
                      : null,
              icon: const Icon(Icons.gavel, color: Colors.white),
              label:
                  _isSubmitting
                      ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : Text(
                        _minimumNextBid == null
                            ? 'Quick Bid'
                            : 'Bid Rs. ${_formatAmount(_minimumNextBid!)}',
                      ),
            ),
          ),
        ],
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
              'Suggested next bid: Rs. ${_formatAmount(_minimumNextBid!)}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        if (widget.canSell &&
            _currentHighestBid != null &&
            widget.onSell != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: widget.isSellLoading ? null : widget.onSell,
                icon:
                    widget.isSellLoading
                        ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : const Icon(Icons.handshake_outlined),
                label: const Text('Sell to Highest Bidder'),
              ),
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
