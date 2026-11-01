import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahar_dairy_farm/admin/admin_navigation_menu.dart';
import 'package:mahar_dairy_farm/animals/providers/animal_provider.dart';
import 'package:mahar_dairy_farm/authentication/demo_accounts.dart';
import 'package:mahar_dairy_farm/authentication/screens/login/login.dart';
import 'package:mahar_dairy_farm/authentication/screens/login/login_controller.dart';
import 'package:mahar_dairy_farm/authentication/user/providers/user_provider.dart';
import 'package:mahar_dairy_farm/user/user_navigation_menu.dart';
import 'package:mahar_dairy_farm/utils/roles.dart';
import 'package:provider/provider.dart';

void main() {
  test('debug login accepts demo usernames without an email domain', () {
    expect(DemoAccounts.isAllowedIdentifier('admin'), isTrue);
    expect(DemoAccounts.isAllowedIdentifier('user'), isTrue);
    expect(DemoAccounts.isAllowedIdentifier('person'), isFalse);
    expect(DemoAccounts.isAllowedIdentifier('buyer@gmail.com'), isTrue);
  });

  test('backend roles map admin to Admin Dashboard and user/buyer to User', () {
    expect(AppRoles.normalize('admin'), AppRoles.admin);
    expect(AppRoles.normalize('buyer'), AppRoles.user);
    expect(AppRoles.label('user'), 'User');
    expect(AppRoles.label('buyer'), 'User');
    expect(AppRoles.homeFor('admin'), isA<AdminNavigationMenu>());
    expect(AppRoles.homeFor('user'), isA<UserNavigationMenu>());
    expect(AppRoles.homeFor('buyer'), isA<UserNavigationMenu>());
  });

  testWidgets('login sends demo usernames to the API and opens Admin Dashboard', (
    tester,
  ) async {
    String? sentEmail;
    String? sentPassword;
    final controller = LoginController(
      signIn: ({required email, required password}) async {
        sentEmail = email;
        sentPassword = password;
        return {
          'token': 'demo-token',
          'user': {
            'id': 'admin-id',
            'fullName': 'Demo Admin',
            'username': 'admin',
            'email': 'admin@mahar-dairy.local',
            'phoneNumber': '',
            'profilePicture': '',
            'role': 'admin',
            'emailVerified': true,
          },
        };
      },
    );
    controller.email.text = 'admin';
    controller.password.text = '123';

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => UserProvider()),
          ChangeNotifierProvider(
            create: (_) => AnimalProvider(fetchAnimals: ({
              status,
              saleType,
              type,
              search,
              int limit = 20,
              int offset = 0,
              bool publicOnly = true,
            }) async => const []),
          ),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => controller.login(context),
                child: const Text('Sign In'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Sign In'));
    await tester.pump();
    await tester.pump();

    expect(sentEmail, 'admin');
    expect(sentPassword, '123');
    expect(find.byType(AdminNavigationMenu), findsOneWidget);
    controller.dispose();
  });

  testWidgets('login uses the API user role to open the User Dashboard', (
    tester,
  ) async {
    final controller = LoginController(
      signIn: ({required email, required password}) async {
        return {
          'token': 'demo-token',
          'user': {
            'id': 'user-id',
            'fullName': 'Demo User',
            'username': 'user',
            'email': 'user@mahar-dairy.local',
            'phoneNumber': '',
            'profilePicture': '',
            'role': 'user',
            'emailVerified': true,
          },
        };
      },
    );
    controller.email.text = 'user';
    controller.password.text = '123';

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => UserProvider()),
          ChangeNotifierProvider(
            create: (_) => AnimalProvider(fetchAnimals: ({
              status,
              saleType,
              type,
              search,
              int limit = 20,
              int offset = 0,
              bool publicOnly = true,
            }) async => const []),
          ),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => controller.login(context),
                child: const Text('Sign In'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Sign In'));
    await tester.pump();
    await tester.pump();

    expect(find.byType(UserNavigationMenu), findsOneWidget);
    controller.dispose();
  });

  testWidgets('login screen allows usernames in debug mode', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('Email or username'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'admin');
    expect(find.text('admin'), findsOneWidget);
  });
}
