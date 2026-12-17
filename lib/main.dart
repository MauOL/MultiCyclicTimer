import 'app.dart';
import 'package:flutter/material.dart';
import 'core/app_persistence.dart';
import 'core/foreground_service.dart';
import 'core/notification_service.dart';
import 'state/chain_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppPersistence.instance.init();
  await NotificationService.instance.init();
  await AppForegroundService.instance.init();  
  ChainStore.instance.loadFrom(AppPersistence.instance.loadChainSteps());
  runApp(const MyApp());
}