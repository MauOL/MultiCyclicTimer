import 'package:flutter/material.dart';
import 'core/app_theme.dart';
import 'core/notification_service.dart';
import 'screens/home_screen.dart';
import 'state/theme_store.dart';

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  bool _permissionsRequested = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _requestPermissions());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _requestPermissions() async {
    if (_permissionsRequested) return;
    _permissionsRequested = true;
    await NotificationService.instance.requestPermissions();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeStore.instance,
      builder: (BuildContext context, Widget? _) {
        return MaterialApp(
          title: 'Multi Cyclic Timer',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(
            seedColor: ThemeStore.instance.seed,
            dark: ThemeStore.instance.isDark,
          ),
          home: const HomeScreen(),
        );
      },
     );
  }
}