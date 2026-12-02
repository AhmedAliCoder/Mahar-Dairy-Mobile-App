import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/my_animal_listings_screen.dart';
import 'package:mahar_dairy_farm/orders/models/order_model.dart';

void main() {
  testWidgets(
    'seller reviews the latest bid and confirms an early auction sale',
    (tester) async {
      final animal = AnimalModel.empty().copyWith(
        id: 'animal-1',
        ownerId: 'seller-1',
        animalType: 'Cow',
        breed: 'Sahiwal',
        status: 'approved',
        saleType: 'auction',
        startPrice: '100000',
        auctionEndDateTime: DateTime.now().add(const Duration(days: 3)),
        bidCount: 3,
      );
      var summaryRequests = 0;
      String? settledAnimalId;
      String? settledBidId;

      Future<Map<String, dynamic>> loadSummary(String animalId) async {
        summaryRequests++;
        expect(animalId, animal.id);
        return {
          'biddingAllowed': true,
          'auctionEndAt':
              DateTime.now()
                  .add(const Duration(days: 2, hours: 5))
                  .toIso8601String(),
          'bidCount': 3,
          'bids': [
            {
              'id': 'bid-highest',
              'amount': 150000,
              'bidderName': 'Winning Buyer',
            },
            {'id': 'bid-lower', 'amount': 120000, 'bidderName': 'Other Buyer'},
          ],
        };
      }

      await tester.pumpWidget(
        MaterialApp(
          home: MyAnimalListingsScreen(
            loadAnimals: () async => [animal],
            loadOfflineDrafts: () async => [],
            loadBidSummary: loadSummary,
            settleAuction: (animalId, {expectedBidId}) async {
              settledAnimalId = animalId;
              settledBidId = expectedBidId;
              return const OrderModel(
                id: 'order-1',
                animalId: 'animal-1',
                buyerId: 'buyer-1',
                sellerId: 'seller-1',
                amount: 150000,
                status: 'pending',
              );
            },
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Listing status: Early Sale Available'), findsOneWidget);
      final sellButton = find.text('Sell to Highest Bidder');
      expect(sellButton, findsOneWidget);
      await tester.tap(sellButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(
        find.textContaining(
          'Are you sure you want to sell this animal to the current highest bidder',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Winning Buyer'), findsOneWidget);
      expect(find.textContaining('Rs. 150,000'), findsOneWidget);
      expect(find.textContaining('Number of bids: 3'), findsOneWidget);
      expect(find.text('Confirm Early Sale'), findsNWidgets(2));

      await tester.tap(
        find.widgetWithText(ElevatedButton, 'Confirm Early Sale'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(summaryRequests, 3);
      expect(settledAnimalId, 'animal-1');
      expect(settledBidId, 'bid-highest');
      expect(find.textContaining('awaiting payment'), findsOneWidget);
    },
  );

  testWidgets('early sale button is hidden when there are no bids', (
    tester,
  ) async {
    final animal = AnimalModel.empty().copyWith(
      id: 'animal-2',
      status: 'approved',
      saleType: 'auction',
      auctionEndDateTime: DateTime.now().add(const Duration(days: 1)),
      bidCount: 0,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: MyAnimalListingsScreen(
          loadAnimals: () async => [animal],
          loadOfflineDrafts: () async => [],
          loadBidSummary:
              (_) async => {'biddingAllowed': true, 'bids': const []},
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Listing status: Active Auction'), findsOneWidget);
    expect(find.text('Sell to Highest Bidder'), findsNothing);
  });
}
