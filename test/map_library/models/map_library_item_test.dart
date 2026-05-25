import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/map_library/models/map_library_item.dart';

void main() {
  group('MapLibraryItem.fromJson', () {
    test('parses complete JSON', () {
      final item = MapLibraryItem.fromJson({
        'key': 'sofya_outskirts',
        'name': 'Sofya City Outskirts',
        'region': 'Sofya',
        'recommendedLevelMin': 1,
        'recommendedLevelMax': 10,
        'monsterIds': ['monster_001', 'monster_002'],
      });
      expect(item.key, 'sofya_outskirts');
      expect(item.name, 'Sofya City Outskirts');
      expect(item.region, 'Sofya');
      expect(item.recommendedLevelMin, 1);
      expect(item.recommendedLevelMax, 10);
      expect(item.monsterIds, ['monster_001', 'monster_002']);
    });

    test('handles missing fields with defaults', () {
      final item = MapLibraryItem.fromJson(<String, dynamic>{});
      expect(item.key, '');
      expect(item.name, '');
      expect(item.region, '');
      expect(item.recommendedLevelMin, 0);
      expect(item.recommendedLevelMax, 0);
      expect(item.monsterIds, isEmpty);
    });

    test('handles null values', () {
      final item = MapLibraryItem.fromJson({
        'key': null,
        'name': null,
        'recommendedLevelMin': null,
        'monsterIds': null,
      });
      expect(item.key, '');
      expect(item.name, '');
      expect(item.recommendedLevelMin, 0);
      expect(item.monsterIds, isEmpty);
    });

    test('parses levels from strings', () {
      final item = MapLibraryItem.fromJson({
        'recommendedLevelMin': '5',
        'recommendedLevelMax': '20',
      });
      expect(item.recommendedLevelMin, 5);
      expect(item.recommendedLevelMax, 20);
    });

    test('parses levels from doubles', () {
      final item = MapLibraryItem.fromJson({
        'recommendedLevelMin': 3.7,
        'recommendedLevelMax': 15.2,
      });
      expect(item.recommendedLevelMin, 3);
      expect(item.recommendedLevelMax, 15);
    });

    test('filters empty strings from monsterIds', () {
      final item = MapLibraryItem.fromJson({
        'monsterIds': ['mon_1', '', '  ', 'mon_2'],
      });
      expect(item.monsterIds, ['mon_1', 'mon_2']);
    });

    test('handles non-list monsterIds', () {
      final item = MapLibraryItem.fromJson({'monsterIds': 'not a list'});
      expect(item.monsterIds, isEmpty);
    });

    test('trims string values', () {
      final item = MapLibraryItem.fromJson({
        'key': '  map_01  ',
        'name': '  Test Map  ',
        'region': '  TestRegion  ',
      });
      expect(item.key, 'map_01');
      expect(item.name, 'Test Map');
      expect(item.region, 'TestRegion');
    });
  });

  group('MapMonsterInfo.fromJson', () {
    test('parses complete JSON', () {
      final info = MapMonsterInfo.fromJson({
        'id': 'monster_001',
        'name': 'Goblin',
        'level': 10,
        'element': 'neutral',
        'family': 'goblin',
      });
      expect(info.id, 'monster_001');
      expect(info.name, 'Goblin');
      expect(info.level, 10);
      expect(info.element, 'neutral');
      expect(info.family, 'goblin');
    });

    test('handles missing fields', () {
      final info = MapMonsterInfo.fromJson(<String, dynamic>{});
      expect(info.id, '');
      expect(info.name, '');
      expect(info.level, 0);
      expect(info.element, '');
      expect(info.family, '');
    });

    test('parses level from string', () {
      final info = MapMonsterInfo.fromJson({'level': '25'});
      expect(info.level, 25);
    });
  });
}
