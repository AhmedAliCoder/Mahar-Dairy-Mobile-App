import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'queues an offline animal draft and retries with the same operation id',
    () async {
      SharedPreferences.setMockInitialValues({'userId': 'seller-1'});
      var failRequest = true;
      final idempotencyKeys = <String?>[];
      final client = MockClient((request) async {
        idempotencyKeys.add(request.headers['Idempotency-Key']);
        if (failRequest) throw http.ClientException('Backend unavailable.');
        return http.Response(
          jsonEncode({
            'animalId': 'server-animal-1',
            'message': 'Submitted for approval.',
          }),
          201,
        );
      });
      final repository = AnimalRepository(
        client: client,
        apiBaseUrl: 'http://localhost:5000',
        authHeaders: () async => {'Authorization': 'Bearer local-test-token'},
        jsonHeaders: () async => {'Authorization': 'Bearer local-test-token'},
      );
      final image = XFile.fromData(
        Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, 0x00]),
        name: 'cow.jpg',
        mimeType: 'image/jpeg',
      );

      final result = await repository.saveAnimal(
        animal: AnimalModel.empty().copyWith(
          animalType: 'Cow',
          breed: 'Sahiwal',
          saleType: 'fixed',
          fixedPrice: '100000',
        ),
        mainImage: image,
      );

      expect(result.isPendingSync, isTrue);
      final draft = await repository.getOfflineAnimalDrafts();
      expect(draft, hasLength(1));
      expect(draft.single.animal.breed, 'Sahiwal');

      failRequest = false;
      expect(await repository.syncPendingAnimalDrafts(), 0);
      expect(idempotencyKeys, hasLength(2));
      expect(idempotencyKeys[0], isNotEmpty);
      expect(idempotencyKeys[1], idempotencyKeys[0]);
      expect(await repository.getOfflineAnimalDrafts(), isEmpty);
    },
  );
}
