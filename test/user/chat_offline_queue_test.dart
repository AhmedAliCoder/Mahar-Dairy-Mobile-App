import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mahar_dairy_farm/data/services/api_client.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/repositories/chat_repository.dart';
import 'package:mahar_dairy_farm/utils/local_storage/token_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'keeps offline chat pending until the server confirms the retry',
    () async {
      SharedPreferences.setMockInitialValues({'userId': 'buyer-1'});
      var failNextRequest = true;
      final idempotencyKeys = <String?>[];
      final mockClient = MockClient((request) async {
        idempotencyKeys.add(request.headers['Idempotency-Key']);
        if (failNextRequest) {
          failNextRequest = false;
          throw http.ClientException('Backend unavailable.');
        }
        final operationId = request.headers['Idempotency-Key']!;
        return http.Response(
          jsonEncode({
            'message': {
              'id': 'server-message-1',
              'conversationId': 'conversation-1',
              'senderId': 'buyer-1',
              'body': 'Hello seller',
              'clientMessageId': operationId,
              'createdAt': DateTime.now().toIso8601String(),
            },
          }),
          201,
        );
      });
      ApiClient.clientForTesting = mockClient;
      ApiClient.tokenReaderForTesting = () async => 'local-test-token';

      try {
        final queued = await ChatRepository.instance.sendMessage(
          'conversation-1',
          'Hello seller',
        );
        expect(queued.deliveryStatus.name, 'pending');
        expect(await ChatRepository.instance.pendingMessageCount(), 1);

        expect(await ChatRepository.instance.syncPendingMessages(), 0);
        expect(idempotencyKeys, hasLength(2));
        expect(idempotencyKeys[0], isNotEmpty);
        expect(idempotencyKeys[1], idempotencyKeys[0]);
        expect(await ChatRepository.instance.pendingMessageCount(), 0);
      } finally {
        mockClient.close();
        ApiClient.clientForTesting = http.Client();
        ApiClient.tokenReaderForTesting = TokenStorage.read;
      }
    },
  );
}
