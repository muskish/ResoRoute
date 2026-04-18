import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'core/theme/app_theme.dart';
import 'core/services/cache_service.dart';
import 'features/auth/login_screen.dart';
import 'features/dashboard/volunteer_home_screen.dart';

// FCM background handler — must be top-level function
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // Task data will be in message.data
  // On tap: handled by FirebaseMessaging.onMessageOpenedApp below
  debugPrint('[FCM Background] ${message.data}');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase init
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Hive init
  final cache = CacheService();
  await cache.init();

  runApp(ResoRouteApp(cache: cache));
}

class ResoRouteApp extends StatefulWidget {
  final CacheService cache;
  const ResoRouteApp({super.key, required this.cache});

  @override
  State<ResoRouteApp> createState() => _ResoRouteAppState();
}

class _ResoRouteAppState extends State<ResoRouteApp> {
  @override
  void initState() {
    super.initState();
    // FCM foreground messages
    FirebaseMessaging.onMessage.listen((msg) => debugPrint('[FCM] Foreground: ${msg.data}'));
    // Tapped from notification tray
    FirebaseMessaging.onMessageOpenedApp.listen((msg) => debugPrint('[FCM] Opened: ${msg.data}'));
  }

  @override
  Widget build(BuildContext context) {
    final token       = widget.cache.getToken();
    final activeTask  = widget.cache.getActiveTask();

    return MaterialApp(
      title: 'ResoRoute',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: token != null
          ? VolunteerHomeScreen(
              token: token,
              volunteerId: activeTask?['volunteer_id'] ?? '',
              cache: widget.cache,
            )
          : LoginScreen(cache: widget.cache),
    );
  }
}
