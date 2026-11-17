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

  void useTokenReader(Future<String?> Function() reader) {
    final originalReader = ApiClient.tokenReaderForTesting;
    ApiClient.tokenReaderForTesting = reader;
    addTearDown(() => ApiClient.tokenReaderForTesting = originalReader);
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
        'identifier': 'admin@gmail.com',
        'password': 'test-password',
      });

      expect(sentRequest.method, 'POST');
      expect(sentRequest.url.path, '/api/auth/login');
      expect(sentRequest.headers['accept'], 'application/json');
      expect(sentRequest.headers['content-type'], 'application/json');
      expect(jsonDecode(sentRequest.body), {
        'identifier': 'admin@gmail.com',
        'password': 'test-password',
      });
      expect(response['token'], 'test-token');
      expect((response['user'] as Map<String, dynamic>)['role'], 'admin');
    },
  );

  test(
    'login forwards a demo username through the existing auth endpoint',
    () async {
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
        'identifier': 'user',
        'password': '123',
      });

      expect(sentRequest.url.path, '/api/auth/login');
      expect(jsonDecode(sentRequest.body), {
        'identifier': 'user',
        'password': '123',
      });
      expect((response['user'] as Map<String, dynamic>)['role'], 'user');
    },
  );

  test('authenticated requests send the saved bearer token', () async {
    late http.Request sentRequest;
    useTokenReader(() async => 'saved-session-token');
    useClient(
      MockClient((request) async {
        sentRequest = request;
        return http.Response(
          jsonEncode({
            'user': {'id': 'user-1'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    await ApiClient.get('auth/me', authenticated: true);

    expect(sentRequest.headers['authorization'], 'Bearer saved-session-token');
  });

  test(
    'logout sends an authenticated POST to revoke the current session',
    () async {
      late http.Request sentRequest;
      useTokenReader(() async => 'saved-session-token');
      useClient(
        MockClient((request) async {
          sentRequest = request;
          return http.Response(
            jsonEncode({'message': 'You have been signed out.'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      await ApiClient.post('auth/logout', const {}, authenticated: true);

      expect(sentRequest.method, 'POST');
      expect(sentRequest.url.path, '/api/auth/logout');
      expect(
        sentRequest.headers['authorization'],
        'Bearer saved-session-token',
      );
      expect(jsonDecode(sentRequest.body), isEmpty);
    },
  );

  test(
    'login surfaces a JSON authentication error with its HTTP status',
    () async {
      useClient(
        MockClient(
          (_) async => http.Response(
            jsonEncode({'error': 'Invalid username/email or password.'}),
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
                'Invalid username/email or password.',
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
                'Unable to connect to the server. Please try again.',
              )
              .having((error) => error.statusCode, 'statusCode', isNull),
        ),
      );
    },
  );
}
