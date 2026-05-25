import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/monster_library/models/monster_library_item.dart';

void main() {
  group('MonsterLibraryItem.fromJson', () {
    test('parses complete JSON', () {
      final item = MonsterLibraryItem.fromJson({
        'id': 'monster_001',
        'name': 'Goblin',
        'level': 10,
        'hp': 500,
        'element': 'neutral',
        'family': 'goblin',
        'mapKey': 'map_001',
        'drops': ['Iron Sword', 'Potion'],
      }, mapName: 'Sofya City Outskirts');
      expect(item.id, 'monster_001');
      expect(item.name, 'Goblin');
      expect(item.level, 10);
      expect(item.hp, 500);
      expect(item.element, 'neutral');
      expect(item.family, 'goblin');
      expect(item.mapKey, 'map_001');
      expect(item.mapName, 'Sofya City Outskirts');
      expect(item.drops, ['Iron Sword', 'Potion']);
    });

    test('handles missing fields with defaults', () {
      final item = MonsterLibraryItem.fromJson(
        <String, dynamic>{},
        mapName: '',
      );
      expect(item.id, '');
      expect(item.name, '');
      expect(item.level, 0);
      expect(item.hp, 0);
      expect(item.element, '');
      expect(item.family, '');
      expect(item.mapKey, '');
      expect(item.mapName, '');
      expect(item.drops, isEmpty);
    });

    test('handles null fields', () {
      final item = MonsterLibraryItem.fromJson({
        'id': null,
        'name': null,
        'level': null,
        'hp': null,
        'drops': null,
      }, mapName: 'TestMap');
      expect(item.id, '');
      expect(item.name, '');
      expect(item.level, 0);
      expect(item.hp, 0);
      expect(item.drops, isEmpty);
      expect(item.mapName, 'TestMap');
    });

    test('parses level from string', () {
      final item = MonsterLibraryItem.fromJson({'level': '42'}, mapName: '');
      expect(item.level, 42);
    });

    test('parses level from double', () {
      final item = MonsterLibraryItem.fromJson({'level': 15.7}, mapName: '');
      expect(item.level, 15);
    });

    test('handles non-numeric level string', () {
      final item = MonsterLibraryItem.fromJson({'level': 'abc'}, mapName: '');
      expect(item.level, 0);
    });

    test('filters empty strings from drops', () {
      final item = MonsterLibraryItem.fromJson({
        'drops': ['Sword', '', '  ', 'Shield'],
      }, mapName: '');
      expect(item.drops, ['Sword', 'Shield']);
    });

    test('handles non-list drops value', () {
      final item = MonsterLibraryItem.fromJson({
        'drops': 'not a list',
      }, mapName: '');
      expect(item.drops, isEmpty);
    });

    test('trims string values', () {
      final item = MonsterLibraryItem.fromJson({
        'id': '  mon_01  ',
        'name': '  Goblin King  ',
        'element': '  fire  ',
      }, mapName: '');
      expect(item.id, 'mon_01');
      expect(item.name, 'Goblin King');
      expect(item.element, 'fire');
    });
  });
}
