import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';

const _boxName = 'resoroute_cache';

class CacheService {
  late Box _box;

  Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox(_boxName);
  }

  // Active task
  Future<void> saveActiveTask(Map<String, dynamic> taskData) async {
    await _box.put('active_task', jsonEncode(taskData));
  }

  Map<String, dynamic>? getActiveTask() {
    final raw = _box.get('active_task') as String?;
    return raw != null ? jsonDecode(raw) as Map<String, dynamic> : null;
  }

  Future<void> clearActiveTask() => _box.delete('active_task');

  // Queued location pings (for offline → flush on reconnect)
  Future<void> queuePing(Map<String, dynamic> ping) async {
    final pings = getPendingPings()..add(ping);
    await _box.put('pending_pings', jsonEncode(pings));
  }

  List<Map<String, dynamic>> getPendingPings() {
    final raw = _box.get('pending_pings') as String?;
    if (raw == null) return [];
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> clearPendingPings() => _box.delete('pending_pings');

  // JWT token
  Future<void> saveToken(String token) => _box.put('jwt_token', token);
  String? getToken() => _box.get('jwt_token') as String?;
  Future<void> clearToken() => _box.delete('jwt_token');

  // Volunteer ID
  Future<void> saveVolunteerId(String id) => _box.put('vol_id', id);
  String? getVolunteerId() => _box.get('vol_id') as String?;

  // Completed tasks history
  Future<void> saveCompletedTask(Map<String, dynamic> taskData) async {
    final list = getCompletedTasks();
    // Prepend so newest is first; cap at 50 entries
    list.insert(0, {...taskData, '_completedAt': DateTime.now().toIso8601String()});
    if (list.length > 50) list.removeLast();
    await _box.put('completed_tasks', jsonEncode(list));
  }

  List<Map<String, dynamic>> getCompletedTasks() {
    final raw = _box.get('completed_tasks') as String?;
    if (raw == null) return [];
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> clearCompletedTasks() => _box.delete('completed_tasks');

  // Reported tasks — tasks this volunteer filed themselves
  Future<void> saveReportedTask(Map<String, dynamic> taskData) async {
    final list = getReportedTasks();
    // Avoid duplicates
    list.removeWhere((t) => t['task_id'] == taskData['task_id']);
    list.insert(0, {...taskData, '_reportedAt': DateTime.now().toIso8601String()});
    if (list.length > 20) list.removeLast();
    await _box.put('reported_tasks', jsonEncode(list));
  }

  List<Map<String, dynamic>> getReportedTasks() {
    final raw = _box.get('reported_tasks') as String?;
    if (raw == null) return [];
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> updateReportedTaskStatus(String taskId, Map<String, dynamic> update) async {
    final list = getReportedTasks();
    final idx  = list.indexWhere((t) => t['task_id'] == taskId);
    if (idx != -1) {
      list[idx] = {...list[idx], ...update};
      await _box.put('reported_tasks', jsonEncode(list));
    }
  }
}
