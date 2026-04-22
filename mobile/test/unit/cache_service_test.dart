import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:resoroute_mobile/core/services/cache_service.dart';

void main() {
  late CacheService cache;

  setUpAll(() async {
    // Initialize temporary Hive for tests
    Hive.init('test_hive_data');
  });

  setUp(() async {
    cache = CacheService();
    await cache.init();
    await cache.clearActiveTask();
    await cache.clearPendingPings();
  });

  tearDownAll(() async {
    await Hive.deleteFromDisk();
  });

  group('CacheService Tests', () {
    test('Can save and retrieve active task', () async {
      final mockTask = {'task_id': '123', 'status': 'assigned'};
      await cache.saveActiveTask(mockTask);

      final retrieved = cache.getActiveTask();
      expect(retrieved, isNotNull);
      expect(retrieved!['task_id'], '123');
    });

    test('Can queue and retrieve offline pings', () async {
      final ping = {'lat': 12.0, 'lng': 45.0};
      await cache.queuePing(ping);

      final pings = cache.getPendingPings();
      expect(pings.length, 1);
      expect(pings.first['lat'], 12.0);
    });
  });
}
