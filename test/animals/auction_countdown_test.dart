import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/animals/widgets/auction_countdown.dart';

void main() {
  test('shows whole days while at least one day remains', () {
    expect(formatAuctionRemaining(const Duration(days: 5)), '5 Days');
    expect(formatAuctionRemaining(const Duration(days: 2)), '2 Days');
    expect(formatAuctionRemaining(const Duration(days: 1)), '1 Day');
  });

  test('shows hours, minutes, and seconds below one day', () {
    expect(
      formatAuctionRemaining(
        const Duration(hours: 23, minutes: 25, seconds: 30),
      ),
      '23h 25m 30s',
    );
    expect(
      formatAuctionRemaining(const Duration(minutes: 45, seconds: 20)),
      '45m 20s',
    );
    expect(formatAuctionRemaining(const Duration(seconds: 35)), '35s');
  });

  test('shows ended auctions', () {
    expect(formatAuctionRemaining(Duration.zero), 'Auction Ended');
    expect(
      formatAuctionRemaining(const Duration(seconds: -1)),
      'Auction Ended',
    );
  });
}
