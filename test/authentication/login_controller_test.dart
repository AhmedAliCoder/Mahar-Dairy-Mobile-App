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
    expect(DemoAccounts.isAllowedIdentifier('person'), isTrue);
    expect(DemoAccounts.isAllowedIdentifier('buyer@gmail.com'), isTrue);
    expect(DemoAccounts.isAllowedIdentifier('not-an-email@'), isFalse);
  });

  test('backend roles map admin to Admin Dashboard and user/buyer to User', () {
    expect(AppRoles.normalize('admin'), AppRoles.admin);
    expect(AppRoles.normalize('buyer'), AppRoles.user);
    expect(AppRoles.label('user'), 'User');
    expect(AppRoles.label('buyer'), 'User');
    expect(AppRoles.homeFor('admin'), isA<AdminNavigationMenu>());
    expect(AppRoles.homeFor('user'), isA<UserNavigationMenu>());
    expect(AppRoles.homeFor('buyer'), isA<UserNavigationMenu>());
    expect(AppRoles.auctionIndexFor('admin'), 3);
    expect(AppRoles.auctionIndexFor('user'), 2);
    expect(
      AppRoles.auctionHomeFor('admin'),
      isA<AdminNavigationMenu>(),
    );
    expect(
      AppRoles.auctionHomeFor('user'),
      isA<UserNavigationMenu>(),
    );
  });

  testWidgets('admin navigation can open on Auctions after listing creation', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AppRoles.auctionHomeFor(AppRoles.admin),
      ),
    );

    expect(find.text('Auction'), findsWidgets);
    expect(find.text('Add New Animal'), findsOneWidget);
  });

  testWidgets('user navigation can open on Auction after listing creation', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AppRoles.auctionHomeFor(AppRoles.user),
      ),
    );

    expect(find.text('Auction'), findsWidgets);
    expect(find.text('Start New Auction'), findsOneWidget);
  });

  testWidgets(
    'login sends demo usernames to the API and opens Admin Dashboard',
    (tester) async {
      String? sentEmail;
      String? sentPassword;
      final controller = LoginController(
        signIn: ({required identifier, required password}) async {
          sentEmail = identifier;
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
              create:
                  (_) => AnimalProvider(
                    fetchAnimals:
                        ({
                          String? status,
                          String? saleType,
                          String? type,
                          String? search,
                          int limit = 20,
                          int offset = 0,
                          bool publicOnly = true,
                        }) async => const [],
                  ),
            ),
          ],
          child: MaterialApp(
            home: Builder(
              builder:
                  (context) => Scaffold(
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
    },
  );

  testWidgets('login uses an email and API role to open the User Dashboard', (
    tester,
  ) async {
    String? sentEmail;
    final controller = LoginController(
      signIn: ({required identifier, required password}) async {
        sentEmail = identifier;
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
    controller.email.text = 'user@mahar-dairy.local';
    controller.password.text = '123';

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => UserProvider()),
          ChangeNotifierProvider(
            create:
                (_) => AnimalProvider(
                  fetchAnimals:
                      ({
                        String? status,
                        String? saleType,
                        String? type,
                        String? search,
                        int limit = 20,
                        int offset = 0,
                        bool publicOnly = true,
                      }) async => const [],
                ),
          ),
        ],
        child: MaterialApp(
          home: Builder(
            builder:
                (context) => Scaffold(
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

    expect(sentEmail, 'user@mahar-dairy.local');
    expect(find.byType(UserNavigationMenu), findsOneWidget);
    controller.dispose();
  });

  testWidgets('login screen keeps its existing layout and accepts usernames', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('Email or Username'), findsOneWidget);
    expect(find.text('Quick demo login'), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'admin');
    expect(find.text('admin'), findsOneWidget);
  });

  testWidgets('login reports empty username and password separately', (
    tester,
  ) async {
    final controller = LoginController(
      signIn: ({required identifier, required password}) {
        fail('Authentication should not be called for empty values.');
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder:
              (context) => Scaffold(
                body: TextButton(
                  onPressed: () => controller.login(context),
                  child: const Text('Sign In'),
                ),
              ),
        ),
      ),
    );

    await tester.tap(find.text('Sign In'));
    await tester.pump();
    expect(find.text('Please enter your username or email.'), findsOneWidget);

    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();
    controller.email.text = 'admin';
    await tester.tap(find.text('Sign In'));
    await tester.pump();
    expect(find.text('Please enter your password.'), findsOneWidget);
    controller.dispose();
  });
}
