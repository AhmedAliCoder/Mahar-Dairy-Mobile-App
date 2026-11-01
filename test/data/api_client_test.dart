import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mahar_dairy_farm/data/services/api_client.dart';

void main() {
  void useClient(http.Client client) {
    final originalClient = ApiClient.clientForTesting;
    ApiClient.clientForTesting = client;
    addTearDown(() {
      ApiClient.clientForTesting = originalClient;
      client.close();
    });
  }

  test(
    'login sends the API request contract and parses a success response',
    () async {
      late http.Request sentRequest;
      useClient(
        MockClient((request) async {
          sentRequest = request;
          return http.Response(
            jsonEncode({
              'token': 'test-token',
              'user': {'id': 'owner-1', 'role': 'admin'},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      final response = await ApiClient.post('auth/login', {
        'email': 'admin@gmail.com',
        'password': 'test-password',
      });

      expect(sentRequest.method, 'POST');
      expect(sentRequest.url.path, '/api/auth/login');
      expect(sentRequest.headers['accept'], 'application/json');
      expect(sentRequest.headers['content-type'], 'application/json');
      expect(jsonDecode(sentRequest.body), {
        'email': 'admin@gmail.com',
        'password': 'test-password',
      });
      expect(response['token'], 'test-token');
      expect((response['user'] as Map<String, dynamic>)['role'], 'admin');
    },
  );

  test('login forwards a demo username through the existing auth endpoint', () async {
    late http.Request sentRequest;
    useClient(
      MockClient((request) async {
        sentRequest = request;
        return http.Response(
          jsonEncode({
            'token': 'demo-token',
            'user': {'id': 'user-1', 'username': 'user', 'role': 'user'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final response = await ApiClient.post('auth/login', {
      'email': 'user',
      'password': '123',
    });

    expect(sentRequest.url.path, '/api/auth/login');
    expect(jsonDecode(sentRequest.body), {
      'email': 'user',
      'password': '123',
    });
    expect((response['user'] as Map<String, dynamic>)['role'], 'user');
  });

  test(
    'login surfaces a JSON authentication error with its HTTP status',
    () async {
      useClient(
        MockClient(
          (_) async => http.Response(
            jsonEncode({'error': 'Email or password is incorrect.'}),
            401,
            headers: {'content-type': 'application/json'},
          ),
        ),
      );

      await expectLater(
        ApiClient.post('auth/login', {
          'email': 'admin@gmail.com',
          'password': 'invalid-password',
        }),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'statusCode', 401)
              .having(
                (error) => error.message,
                'message',
                'Email or password is incorrect.',
              ),
        ),
      );
    },
  );

  test(
    'login reports transport failures with a safe connection message',
    () async {
      useClient(
        MockClient((request) async {
          throw http.ClientException('XMLHttpRequest error.', request.url);
        }),
      );

      await expectLater(
        ApiClient.post('auth/login', {
          'email': 'admin@gmail.com',
          'password': 'test-password',
        }),
        throwsA(
          isA<ApiException>()
              .having(
                (error) => error.message,
                'message',
                'Could not reach the server. Check your connection and try again.',
              )
              .having((error) => error.statusCode, 'statusCode', isNull),
        ),
      );
    },
  );
}
