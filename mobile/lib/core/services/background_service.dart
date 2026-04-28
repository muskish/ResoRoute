import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:battery_plus/battery_plus.dart';
import '../constants.dart';
import '../services/websocket_service.dart';
import '../services/cache_service.dart';

/// Initializes the background service. Call once from main() before runApp().
Future<void> initBackgroundService() async {
  final service = FlutterBackgroundService();
  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: _backgroundEntryPoint,
      autoStart: false,
      isForegroundMode: true,
      initialNotificationTitle: 'ResoRoute Active',
      initialNotificationContent: 'GPS telemetry running',
      foregroundServiceNotificationId: 888,
      foregroundServiceTypes: [AndroidForegroundType.location],
    ),
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onForeground: _backgroundEntryPoint,
      onBackground: _iosBackground,
    ),
  );
}

/// Sends volunteerId + token to the background isolate so it can ping.
Future<void> startBackgroundPing({required String volunteerId, required String token}) async {
  final service = FlutterBackgroundService();
  if (!(await service.isRunning())) {
    await service.startService();
  }
  service.invoke('start_ping', {'volunteer_id': volunteerId, 'token': token});
}

/// Stops the background ping loop.
void stopBackgroundPing() {
  FlutterBackgroundService().invoke('stop_ping');
}

// ── Background isolate entry point ────────────────────────
@pragma('vm:entry-point')
void _backgroundEntryPoint(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  final battery = Battery();
  final ws      = WebSocketService();
  final cache   = CacheService();
  await cache.init();

  String? volunteerId;
  String? token;
  Timer? pingTimer;

  service.on('start_ping').listen((data) {
    if (data == null) return;
    volunteerId = data['volunteer_id'] as String?;
    token       = data['token'] as String?;

    if (volunteerId == null || volunteerId!.isEmpty) return;

    ws.connect(
      volunteerId: volunteerId!,
      token: token ?? '',
      onDispatch: (payload) async {
        await cache.saveActiveTask(payload);
        // Wake app via notification — handled by FCM if WS is dead
      },
    );

    pingTimer?.cancel();
    pingTimer = Timer.periodic(AppConstants.pingInterval, (_) async {
      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
      } catch (_) {}

      final battLevel = await battery.batteryLevel;

      if (pos != null && volunteerId != null) {
        ws.sendLocationUpdate(
          volunteerId: volunteerId!,
          lat: pos.latitude,
          lng: pos.longitude,
          battery: battLevel,
          status: 'available',
        );
      }
    });
  });

  service.on('stop_ping').listen((_) {
    pingTimer?.cancel();
    ws.dispose();
    service.stopSelf();
  });
}

@pragma('vm:entry-point')
Future<bool> _iosBackground(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  return true;
}
