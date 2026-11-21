import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/animals/widgets/bid_list_box.dart';

void main() {
  const bid = {
    'id': 'bid-1',
    'bidderId': 'buyer-1',
    'bidderName': 'Winning Buyer',
    'amount': 100000,
  };
  final bids = [bid];
  var currentHighestBid = 100000;
  final submitted = <num>[];

  Future<Map<String, dynamic>> loadSummary(String _) async => {
    'currentHighestBid': currentHighestBid,
    'minimumNextBid': currentHighestBid + 5000,
    'biddingAllowed': true,
    'bids': bids,
  };

  Future<void> submitBid(String _, num amount) async {
    submitted.add(amount);
    currentHighestBid = amount.toInt();
  }

  setUp(() {
    currentHighestBid = 100000;
    submitted.clear();
  });

  testWidgets('manual bid validates minimum and quick bid submits suggestion', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BidListBox(
            animalId: 'animal-1',
            loadSummary: loadSummary,
            submitBid: submitBid,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Current highest bid: Rs. 100,000'), findsOneWidget);
    expect(find.text('Suggested next bid: Rs. 105,000'), findsOneWidget);
    expect(
      find.text(
        'Your bid must be equal to or higher than the suggested next bid.',
      ),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), '104999');
    await tester.tap(find.text('Place bid'));
    await tester.pump();
    expect(find.text('The minimum next bid is Rs. 105,000.'), findsOneWidget);
    expect(submitted, isEmpty);

    await tester.tap(find.text('Bid Rs. 105,000'));
    await tester.pumpAndSettle();
    expect(submitted, [105000]);
    expect(find.text('Current highest bid: Rs. 105,000'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '110000');
    await tester.tap(find.text('Place bid'));
    await tester.pumpAndSettle();
    expect(submitted, [105000, 110000]);
    expect(find.text('Current highest bid: Rs. 110,000'), findsOneWidget);
  });

  testWidgets('seller sees bidder and sale action but no bid controls', (
    tester,
  ) async {
    var sellTapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BidListBox(
            animalId: 'animal-1',
            isSeller: true,
            canSell: true,
            onSell: () => sellTapped = true,
            loadSummary: loadSummary,
            submitBid: submitBid,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Winning Buyer'), findsOneWidget);
    expect(find.text('Sell to Highest Bidder'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Place bid'), findsNothing);
    expect(find.textContaining('Bid Rs.'), findsNothing);

    await tester.tap(find.text('Sell to Highest Bidder'));
    expect(sellTapped, isTrue);
  });
}
