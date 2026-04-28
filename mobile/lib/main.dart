import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'core/theme/app_theme.dart';
import 'core/services/cache_service.dart';
import 'core/services/background_service.dart';
import 'features/auth/login_screen.dart';
import 'features/dashboard/volunteer_home_screen.dart';
import 'features/task/task_detail_screen.dart';
import 'core/services/api_service.dart';

/// Global notifications plugin instance
final FlutterLocalNotificationsPlugin localNotifications = FlutterLocalNotificationsPlugin();

/// Show a local notification — call this from anywhere
Future<void> showDispatchNotification({required String title, required String body}) async {
  const androidDetails = AndroidNotificationDetails(
    'resoroute_dispatch',
    'Dispatch Alerts',
    channelDescription: 'Critical emergency dispatch alerts from ResoRoute',
    importance: Importance.max,
    priority: Priority.high,
    playSound: true,
    enableVibration: true,
    color: Color(0xFF00FF41),
    icon: '@mipmap/ic_launcher',
  );
  await localNotifications.show(
    0,
    title,
    body,
    const NotificationDetails(android: androidDetails),
  );
}

// FCM background handler — must be top-level
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('[FCM Background] ${message.data}');
}

// Global navigator key — needed to push routes from outside widget tree (FCM tap)
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint('[main] Failed to load .env file: $e');
  }

  // ── Initialize flutter_local_notifications ────────────────────────────────
  const initSettings = InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
  );
  await localNotifications.initialize(initSettings);

  // ── Request notification permission on Android 13+ ────────────────────────
  final androidPlugin = localNotifications
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  await androidPlugin?.requestNotificationsPermission();

  bool firebaseReady = false;
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    firebaseReady = true;
  } catch (e) {
    debugPrint('[main] Firebase not configured ($e). FCM disabled.');
  }

  // Hive offline cache
  final cache = CacheService();
  await cache.init();

  // Background GPS service
  try {
    await initBackgroundService();
  } catch (e) {
    debugPrint('[main] Background service init failed: $e');
  }

  runApp(ResoRouteApp(cache: cache, firebaseReady: firebaseReady));
}

class ResoRouteApp extends StatefulWidget {
  final CacheService cache;
  final bool firebaseReady;
  const ResoRouteApp({super.key, required this.cache, this.firebaseReady = false});

  @override
  State<ResoRouteApp> createState() => _ResoRouteAppState();
}

class _ResoRouteAppState extends State<ResoRouteApp> {
  @override
  void initState() {
    super.initState();
    if (widget.firebaseReady) _setupFcm();
  }

  void _setupFcm() {
    // Foreground message → show in-app snackbar
    FirebaseMessaging.onMessage.listen((msg) {
      debugPrint('[FCM] Foreground: ${msg.data}');
      final taskData = msg.data;
      if (taskData.containsKey('task_id')) {
        _navigateToTask(taskData);
      }
    });

    // App opened from notification tray (was suspended, not killed)
    FirebaseMessaging.onMessageOpenedApp.listen((msg) {
      debugPrint('[FCM] Opened from tray: ${msg.data}');
      _navigateToTask(msg.data);
    });

    // App was killed → opened via notification
    FirebaseMessaging.instance.getInitialMessage().then((msg) {
      if (msg != null) {
        debugPrint('[FCM] Opened from killed state: ${msg.data}');
        // Delay until navigator is ready
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _navigateToTask(msg.data);
        });
      }
    });
  }

  void _navigateToTask(Map<String, dynamic> taskData) {
    final cache = widget.cache;
    final token = cache.getToken();
    if (token == null || navigatorKey.currentState == null) return;

    // Save to cache immediately so HomeScreen reflects it
    cache.saveActiveTask(taskData);

    navigatorKey.currentState!.push(MaterialPageRoute(
      builder: (_) => TaskDetailScreen(
        taskData: taskData,
        cache: cache,
        api: ApiService(cache),
        currentLat: 0,
        currentLng: 0,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final token      = widget.cache.getToken();
    final activeTask = widget.cache.getActiveTask();

    return MaterialApp(
      title: 'ResoRoute',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      navigatorKey: navigatorKey,
      home: token != null
          ? VolunteerHomeScreen(
              token: token,
              volunteerId: widget.cache.getVolunteerId() ?? 'vol-123',
              cache: widget.cache,
            )
          : LoginScreen(cache: widget.cache),
    );
  }
}
