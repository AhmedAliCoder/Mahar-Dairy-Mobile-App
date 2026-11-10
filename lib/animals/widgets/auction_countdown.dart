import 'dart:async';

import 'package:flutter/material.dart';

String formatAuctionRemaining(Duration remaining) {
  if (remaining <= Duration.zero) return 'Auction Ended';
  remaining = Duration(
    seconds:
        (remaining.inMicroseconds + Duration.microsecondsPerSecond - 1) ~/
        Duration.microsecondsPerSecond,
  );
  if (remaining.inDays >= 1) {
    final days = remaining.inDays;
    return '$days ${days == 1 ? 'Day' : 'Days'}';
  }
  if (remaining.inHours >= 1) {
    return '${remaining.inHours}h '
        '${remaining.inMinutes.remainder(60)}m '
        '${remaining.inSeconds.remainder(60)}s';
  }
  if (remaining.inMinutes >= 1) {
    return '${remaining.inMinutes}m ${remaining.inSeconds.remainder(60)}s';
  }
  return '${remaining.inSeconds}s';
}

class AuctionCountdown extends StatefulWidget {
  const AuctionCountdown({super.key, required this.endAt, this.onEnded});

  final DateTime? endAt;
  final VoidCallback? onEnded;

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
      if (remaining <= Duration.zero) {
        timer.cancel();
        widget.onEnded?.call();
      }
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
