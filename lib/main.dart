import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/providers/animal_provider.dart';
import 'package:mahar_dairy_farm/authentication/user/providers/user_provider.dart';
import 'package:mahar_dairy_farm/my_routes.dart';
import 'package:mahar_dairy_farm/utils/theme/theme.dart';
import 'package:provider/provider.dart';
import 'package:mahar_dairy_farm/SplashScreen/splash.dart';
import 'package:mahar_dairy_farm/utils/controllers/theme_controller.dart';
import 'package:mahar_dairy_farm/common/widgets/connection_status_banner.dart';
import 'package:mahar_dairy_farm/utils/network/connection_monitor.dart';
import 'package:mahar_dairy_farm/utils/offline/offline_sync_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeController = await ThemeController.load();
  final connectionMonitor = ConnectionMonitor.instance;
  final offlineSyncService = OfflineSyncService(
    connectionMonitor: connectionMonitor,
  );
  connectionMonitor.addOnlineHandler(offlineSyncService.syncPendingChanges);
  runApp(
    MyApp(
      themeController: themeController,
      connectionMonitor: connectionMonitor,
    ),
  );
  connectionMonitor.start();
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.themeController,
    required this.connectionMonitor,
  });

  final ThemeController themeController;
  final ConnectionMonitor connectionMonitor;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => AnimalProvider()),
        ChangeNotifierProvider.value(value: themeController),
        ChangeNotifierProvider.value(value: connectionMonitor),
      ],
      child: Consumer<ThemeController>(
        builder:
            (context, controller, _) => MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: TAppTheme.lightTheme,
              darkTheme: TAppTheme.darkTheme,
              themeMode: controller.themeMode,
              routes: MyRoutes.getRoutes(),
              home: const SplashScreen(),
              builder:
                  (context, child) => Column(
                    children: [
                      const ConnectionStatusBanner(),
                      Expanded(child: child ?? const SizedBox.shrink()),
                    ],
                  ),
            ),
      ),
    );
  }
}
