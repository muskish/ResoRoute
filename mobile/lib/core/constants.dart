import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConstants {
  // ── Backend ────────────────────────────────────────────────
  static String get backendHost => dotenv.env['BACKEND_HTTP_URL'] ?? 'http://10.0.2.2:8000';
  static String get webHost     => dotenv.env['WEB_FRONTEND_URL'] ?? 'http://10.0.2.2:3000';
  static String get wsBase      => dotenv.env['BACKEND_WS_URL'] ?? 'ws://10.0.2.2:8000';

  // ── Google Maps ────────────────────────────────────────────
  static String get mapsApiKey  => dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';

  // ── WebSocket endpoints ────────────────────────────────────
  static String volunteerWs(String volunteerId) =>
      '$wsBase/api/v1/ws/volunteers/$volunteerId';

  // ── Telemetry ──────────────────────────────────────────────
  static const Duration pingInterval = Duration(seconds: 30);

  // ── Battery thresholds ─────────────────────────────────────
  static const int batteryWarnThreshold = 20;
}
