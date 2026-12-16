import 'package:flutter/material.dart';
import 'core/foreground_service.dart';
import 'core/notification_service.dart';
import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();
  await AppForegroundService.instance.init();
  runApp(const MyApp());
}