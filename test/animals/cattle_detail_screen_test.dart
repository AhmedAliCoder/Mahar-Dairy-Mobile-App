import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/animals/cattle_detail_screen.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/orders/models/order_model.dart';

void main() {
  const sellerId = 'seller-1';
  const bidId = 'bid-1';

  AnimalModel auctionAnimal({String status = 'approved'}) =>
      AnimalModel.empty().copyWith(
        id: 'animal-1',
        ownerId: sellerId,
        animalType: 'Cow',
        breed: 'Sahiwal',
        gender: 'Female',
        saleType: 'auction',
        status: status,
        startPrice: '100000',
      );

  Future<Map<String, dynamic>> loadSummary(String _) async => {
    'currentHighestBid': 150000,
    'minimumNextBid': 155000,
    'biddingAllowed': true,
    'bids': [
      {
        'id': bidId,
        'bidderId': 'buyer-1',
        'bidderName': 'Winning Buyer',
        'amount': 150000,
      },
    ],
  };

  testWidgets(
    'seller detail hides buyer actions and favorite, and early sells',
    (tester) async {
      final animal = auctionAnimal();
      String? settledBidId;
      await tester.pumpWidget(
        MaterialApp(
          home: CattleDetailScreen(
            animal: animal,
            loadAnimal: (_) async => animal,
            loadCurrentUserId: () async => sellerId,
            loadBidSummary: loadSummary,
            settleAuction: (animalId, expectedBidId) async {
              settledBidId = expectedBidId;
              return const OrderModel(
                id: 'order-1',
                animalId: 'animal-1',
                buyerId: 'buyer-1',
                sellerId: sellerId,
                amount: 150000,
                status: 'pending',
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Contact Seller'), findsNothing);
      expect(find.text('Place bid'), findsNothing);
      expect(find.text('Manage My Listings'), findsOneWidget);
      expect(find.byIcon(Icons.favorite), findsNothing);
      expect(find.text('Current highest bid: Rs. 150,000'), findsOneWidget);
      expect(find.text('Winning Buyer'), findsOneWidget);

      final sellButton = find.text('Sell to Highest Bidder');
      await tester.ensureVisible(sellButton);
      await tester.pump();
      await tester.tap(sellButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.text(
          'Do you want to sell Cow (Sahiwal) to Winning Buyer for Rs. 150,000?',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Confirm Sale'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(settledBidId, bidId);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('another user sees chat and independent bid controls', (
    tester,
  ) async {
    final animal = auctionAnimal();
    await tester.pumpWidget(
      MaterialApp(
        home: CattleDetailScreen(
          animal: animal,
          loadAnimal: (_) async => animal,
          loadCurrentUserId: () async => 'buyer-2',
          loadBidSummary: loadSummary,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Contact Seller'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(find.text('Place bid'), findsOneWidget);
    expect(find.text('Bid Rs. 155,000'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
