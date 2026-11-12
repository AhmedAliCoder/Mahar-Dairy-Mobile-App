import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mahar_dairy_farm/authentication/user/models/user_model.dart';
import 'package:mahar_dairy_farm/authentication/user/repositeries/user_repositories.dart';
import 'package:mahar_dairy_farm/data/services/api_client.dart' as api;

void main() {
  void useClient(http.Client client) {
    final originalClient = api.ApiClient.clientForTesting;
    final originalTokenReader = api.ApiClient.tokenReaderForTesting;
    api.ApiClient.clientForTesting = client;
    api.ApiClient.tokenReaderForTesting = () async => 'session-token';
    addTearDown(() {
      api.ApiClient.clientForTesting = originalClient;
      api.ApiClient.tokenReaderForTesting = originalTokenReader;
      client.close();
    });
  }

  test(
    'fetches the signed-in user from the authenticated profile route',
    () async {
      late http.Request sentRequest;
      useClient(
        MockClient((request) async {
          sentRequest = request;
          return http.Response(
            jsonEncode({
              'user': {
                'id': 'user-1',
                'fullName': 'Test User',
                'username': 'test-user',
                'email': 'test@example.com',
                'phoneNumber': '',
                'profilePicture': '',
                'role': 'user',
              },
            }),
            200,
          );
        }),
      );

      final user = await UserRepository().fetchUserDetails('user-1');

      expect(sentRequest.method, 'GET');
      expect(sentRequest.url.path, '/api/auth/me');
      expect(sentRequest.headers['authorization'], 'Bearer session-token');
      expect(user.id, 'user-1');
    },
  );

  test(
    'updates the signed-in user through the supported profile route',
    () async {
      late http.Request sentRequest;
      useClient(
        MockClient((request) async {
          sentRequest = request;
          return http.Response(
            jsonEncode({
              'user': {
                'id': 'user-1',
                'fullName': 'Updated User',
                'username': 'updated-user',
                'email': 'test@example.com',
                'phoneNumber': '123',
                'profilePicture': '/profile.jpg',
                'role': 'user',
              },
            }),
            200,
          );
        }),
      );

      final user = await UserRepository().updateUserRecord(
        const UserModel(
          id: 'user-1',
          fullName: 'Updated User',
          username: 'updated-user',
          email: 'test@example.com',
          phoneNumber: '123',
          profilePicture: '/profile.jpg',
        ),
      );

      expect(sentRequest.method, 'PATCH');
      expect(sentRequest.url.path, '/api/users/me');
      expect(sentRequest.headers['authorization'], 'Bearer session-token');
      expect(jsonDecode(sentRequest.body), {
        'fullName': 'Updated User',
        'username': 'updated-user',
        'phoneNumber': '123',
        'profilePicture': '/profile.jpg',
      });
      expect(user.id, 'user-1');
    },
  );
}
