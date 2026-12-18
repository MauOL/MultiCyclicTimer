import 'app.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/app_persistence.dart';
import 'core/foreground_service.dart';
import 'core/notification_service.dart';
import 'state/chain_store.dart';
import 'state/theme_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // App diseñada para uso vertical (timer con layout apilado).
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);
  await AppPersistence.instance.init();
  await NotificationService.instance.init();
  await AppForegroundService.instance.init();  
  ChainStore.instance.loadFrom(AppPersistence.instance.loadChainSteps());
  ThemeStore.instance.loadFrom(
    seedKey: AppPersistence.instance.loadThemeSeedKey(),
    isDark: AppPersistence.instance.loadThemeDark(),
  );
  runApp(const MyApp());
}