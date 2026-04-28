import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants.dart';
import '../services/cache_service.dart';

class ApiService {
  final CacheService cache;

  ApiService(this.cache);

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (cache.getToken() != null) 'Authorization': 'Bearer ${cache.getToken()}',
      };

  // ── Auth ───────────────────────────────────────────────────
  Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await http.post(
      Uri.parse('${AppConstants.backendHost}/api/v1/auth/login'),
      headers: _headers,
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception(jsonDecode(res.body)['detail'] ?? 'Login failed');
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required List<String> skills,
  }) async {
    final res = await http.post(
      Uri.parse('${AppConstants.backendHost}/api/v1/auth/register'),
      headers: _headers,
      body: jsonEncode({
        'name': name, 'email': email, 'phone': phone,
        'password': password, 'skills': skills,
      }),
    );
    if (res.statusCode == 201) return jsonDecode(res.body);
    throw Exception(jsonDecode(res.body)['detail'] ?? 'Registration failed');
  }

  // ── Volunteer ──────────────────────────────────────────────
  Future<Map<String, dynamic>> getVolunteer(String id) async {
    final res = await http.get(
      Uri.parse('${AppConstants.backendHost}/api/v1/volunteers/$id'),
      headers: _headers,
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception('Failed to fetch volunteer profile');
  }

  Future<void> updateFcmToken(String volunteerId, String fcmToken) async {
    await http.patch(
      Uri.parse('${AppConstants.backendHost}/api/v1/volunteers/$volunteerId/fcm-token'),
      headers: _headers,
      body: jsonEncode({'fcm_token': fcmToken}),
    );
  }

  Future<void> updateVolunteer(String volunteerId, Map<String, dynamic> data) async {
    final res = await http.patch(
      Uri.parse('${AppConstants.backendHost}/api/v1/volunteers/$volunteerId'),
      headers: _headers,
      body: jsonEncode(data),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to update profile');
    }
  }

  // ── Tasks ──────────────────────────────────────────────────
  Future<void> updateTaskStatus(String taskId, String status) async {
    final res = await http.patch(
      Uri.parse('${AppConstants.backendHost}/api/v1/tasks/$taskId/status'),
      headers: _headers,
      body: jsonEncode({'status': status}),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to update task status');
    }
  }

  Future<Map<String, dynamic>> createTask({
    required String title,
    required String description,
    required double lat,
    required double lng,
  }) async {
    final res = await http.post(
      Uri.parse('${AppConstants.backendHost}/api/v1/tasks'),
      headers: _headers,
      body: jsonEncode({'title': title, 'description': description, 'lat': lat, 'lng': lng}),
    );
    if (res.statusCode == 201) return jsonDecode(res.body);
    throw Exception(jsonDecode(res.body)['detail'] ?? 'Failed to report incident');
  }

  /// Poll status of a specific task (for My Reports tracking)
  Future<Map<String, dynamic>?> getTaskStatus(String taskId) async {
    final res = await http.get(
      Uri.parse('${AppConstants.backendHost}/api/v1/tasks/$taskId'),
      headers: _headers,
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    return null;
  }
}
