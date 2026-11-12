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
  final TextEditingController _amountController = TextEditingController();
  bool _isSubmitting = false;
  bool _isLoadingSnapshot = true;
  bool _biddingAllowed = false;
  Object? _snapshotError;
  Map<String, dynamic>? _snapshot;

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

  Future<void> _loadSnapshot() async {
    if (mounted) {
      setState(() {
        _isLoadingSnapshot = true;
        _snapshotError = null;
      });
    }
    try {
      final snapshot = await AnimalRepository.instance.getBidSnapshot(
        widget.animalId,
      );
      if (!mounted) return;
      setState(() {
        _snapshot = snapshot;
        _biddingAllowed = snapshot['biddingAllowed'] == true;
        _isLoadingSnapshot = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _snapshotError = error;
        _isLoadingSnapshot = false;
      });
    }
  }

  num? get _minimumNextBid =>
      num.tryParse(_snapshot?['minimumNextBid']?.toString() ?? '');

  num? get _currentHighestBid =>
      num.tryParse(_snapshot?['currentHighestBid']?.toString() ?? '');

  DateTime? get _auctionEndAt =>
      DateTime.tryParse(_snapshot?['auctionEndAt']?.toString() ?? '') ??
      widget.auctionEndAt;

  String _formatAmount(num amount) => NumberFormat('#,##0.##').format(amount);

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

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    final bidsData = snapshot?['bids'];
    final bids =
        bidsData is List
            ? bidsData
                .whereType<Map>()
                .map((bid) => Map<String, dynamic>.from(bid))
                .toList()
            : <Map<String, dynamic>>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_isLoadingSnapshot)
          const LinearProgressIndicator()
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              'Current highest bid: ${_currentHighestBid == null ? 'No bids yet' : 'PKR ${_formatAmount(_currentHighestBid!)}'}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        if (_auctionEndAt != null)
          Row(
            children: [
              const Text('Remaining time: '),
              AuctionCountdown(
                endAt: _auctionEndAt,
                onEnded: widget.onAuctionEnd,
              ),
            ],
          ),
        const SizedBox(height: 12),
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
              onPressed: _isSubmitting || !_biddingAllowed ? null : _placeBid,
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
        if (_minimumNextBid != null) ...[
          const SizedBox(height: 8),
          Text(
            'Minimum next bid: Rs. ${_formatAmount(_minimumNextBid!)}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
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
              _isLoadingSnapshot
                  ? const Center(child: CircularProgressIndicator())
                  : _snapshotError != null
                  ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Could not load bids: $_snapshotError',
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: _loadSnapshot,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  )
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
  }
}
