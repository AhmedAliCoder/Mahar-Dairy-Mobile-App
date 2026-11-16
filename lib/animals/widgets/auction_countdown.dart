import 'dart:async';

import 'package:flutter/material.dart';

String formatAuctionRemaining(Duration remaining) {
  if (remaining <= Duration.zero) return 'Auction Ended';

  final displayRemaining =
      remaining.inMilliseconds % 1000 == 0
          ? remaining
          : remaining + const Duration(seconds: 1);

  if (displayRemaining.inDays >= 1) {
    final days = displayRemaining.inDays;
    return '$days ${days == 1 ? 'Day' : 'Days'}';
  }
  if (displayRemaining.inHours >= 1) {
    return '${displayRemaining.inHours}h '
        '${displayRemaining.inMinutes.remainder(60)}m '
        '${displayRemaining.inSeconds.remainder(60)}s';
  }
  if (displayRemaining.inMinutes >= 1) {
    return '${displayRemaining.inMinutes}m ${displayRemaining.inSeconds.remainder(60)}s';
  }
  return '${displayRemaining.inSeconds}s';
}

class AuctionCountdown extends StatefulWidget {
  const AuctionCountdown({super.key, required this.endAt});

  final DateTime? endAt;

  @override
  State<AuctionCountdown> createState() => _AuctionCountdownState();
}

class _AuctionCountdownState extends State<AuctionCountdown> {
  Timer? _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = _calculateRemaining();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant AuctionCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.endAt != widget.endAt) {
      setState(() => _remaining = _calculateRemaining());
      _startTimer();
    }
  }

  Duration _calculateRemaining() {
    final endAt = widget.endAt;
    return endAt == null
        ? Duration.zero
        : endAt.difference(DateTime.now().toUtc());
  }

  void _startTimer() {
    _timer?.cancel();
    if (_remaining <= Duration.zero) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = _calculateRemaining();
      if (mounted) setState(() => _remaining = remaining);
      if (remaining <= Duration.zero) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(
    formatAuctionRemaining(_remaining),
    style: const TextStyle(fontWeight: FontWeight.w600),
  );
}
