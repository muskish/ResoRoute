class AppConstants {
  // Replace with your actual backend URL
  static const String backendHost = 'http://10.0.2.2:8000'; // Android emulator → localhost
  static const String wsBase      = 'ws://10.0.2.2:8000';

  static String volunteerWs(String volunteerId) =>
      '$wsBase/api/v1/ws/volunteers/$volunteerId';

  // Ping interval
  static const Duration pingInterval = Duration(seconds: 30);

  // Battery thresholds
  static const int batteryWarnThreshold = 20;
}
