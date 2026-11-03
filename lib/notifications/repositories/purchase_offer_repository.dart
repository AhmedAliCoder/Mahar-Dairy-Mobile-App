import 'package:mahar_dairy_farm/data/services/api_client.dart';

class PurchaseOfferRepository {
  PurchaseOfferRepository._();
  static final PurchaseOfferRepository instance = PurchaseOfferRepository._();

  Future<Map<String, dynamic>> createForAnimal(String animalId) async {
    final response = await ApiClient.post('purchase-offers', {
      'animalId': animalId,
    }, authenticated: true);
    return Map<String, dynamic>.from(response['offer'] as Map);
  }

  Future<Map<String, dynamic>> getOffer(String offerId) async {
    final response = await ApiClient.get(
      'purchase-offers/$offerId',
      authenticated: true,
    );
    return Map<String, dynamic>.from(response['offer'] as Map);
  }

  Future<Map<String, dynamic>> respond(String offerId, String action) async {
    final response = await ApiClient.post('purchase-offers/$offerId/respond', {
      'action': action,
    }, authenticated: true);
    return Map<String, dynamic>.from(response['offer'] as Map);
  }

  Future<Map<String, dynamic>> confirm(String offerId) async {
    final response = await ApiClient.post(
      'purchase-offers/$offerId/confirm',
      const {},
      authenticated: true,
    );
    return Map<String, dynamic>.from(response['offer'] as Map);
  }
}
