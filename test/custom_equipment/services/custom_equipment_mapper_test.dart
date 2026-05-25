import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/custom_equipment/models/custom_equipment_item.dart';
import 'package:toramonline/custom_equipment/models/custom_equipment_stat.dart';
import 'package:toramonline/custom_equipment/services/custom_equipment_mapper.dart';

void main() {
  final DateTime fixedDate = DateTime.utc(2025, 1, 1);

  group('CustomEquipmentMapper.toEquipmentLibraryItem', () {
    test('maps basic fields correctly', () {
      final item = CustomEquipmentItem(
        id: 'custom_001',
        key: 'fire_sword',
        name: 'Fire Sword',
        category: 'weapon',
        type: '1h_sword',
        stats: const [
          CustomEquipmentStat(statKey: 'ATK', value: 150),
          CustomEquipmentStat(statKey: 'fire_element', value: 5),
        ],
        createdAt: fixedDate,
        updatedAt: fixedDate,
        imageAssetPath: 'assets/custom/sword.png',
        color: 'red',
      );
      final libraryItem = CustomEquipmentMapper.toEquipmentLibraryItem(item);
      expect(libraryItem.key, 'fire_sword');
      expect(libraryItem.name, 'Fire Sword');
      expect(libraryItem.color, 'red');
      expect(libraryItem.type, '1h_sword');
      expect(libraryItem.stats.length, 2);
      expect(libraryItem.stats[0].statKey, 'ATK');
      expect(libraryItem.stats[0].value, 150);
      expect(libraryItem.imageAssetPath, 'assets/custom/sword.png');
      expect(libraryItem.obtainedFrom.length, 1);
      expect(libraryItem.obtainedFrom.first.source, 'Custom Equipment');
      expect(libraryItem.obtainedFrom.first.map, 'Player Created');
      expect(libraryItem.obtainedFrom.first.sourceType, 'custom');
    });

    test('produces positive integer id from string id', () {
      final item = CustomEquipmentItem(
        id: 'test_id_123',
        key: 'k',
        name: 'n',
        category: 'weapon',
        type: '1h_sword',
        stats: const [],
        createdAt: fixedDate,
        updatedAt: fixedDate,
      );
      final libraryItem = CustomEquipmentMapper.toEquipmentLibraryItem(item);
      expect(libraryItem.id, greaterThan(0));
    });

    test('different ids produce different positive integers', () {
      final item1 = CustomEquipmentItem(
        id: 'alpha',
        key: 'k',
        name: 'n',
        category: 'weapon',
        type: '1h_sword',
        stats: const [],
        createdAt: fixedDate,
        updatedAt: fixedDate,
      );
      final item2 = CustomEquipmentItem(
        id: 'beta',
        key: 'k',
        name: 'n',
        category: 'weapon',
        type: '1h_sword',
        stats: const [],
        createdAt: fixedDate,
        updatedAt: fixedDate,
      );
      final id1 = CustomEquipmentMapper.toEquipmentLibraryItem(item1).id;
      final id2 = CustomEquipmentMapper.toEquipmentLibraryItem(item2).id;
      expect(id1, isNot(equals(id2)));
      expect(id1, greaterThan(0));
      expect(id2, greaterThan(0));
    });

    test('maps empty stats list', () {
      final item = CustomEquipmentItem(
        id: 'x',
        key: 'k',
        name: 'n',
        category: 'weapon',
        type: '1h_sword',
        stats: const [],
        createdAt: fixedDate,
        updatedAt: fixedDate,
      );
      final libraryItem = CustomEquipmentMapper.toEquipmentLibraryItem(item);
      expect(libraryItem.stats, isEmpty);
    });
  });

  group('CustomEquipmentMapper.normalizedCategory', () {
    test('returns weapon for weapon input', () {
      expect(CustomEquipmentMapper.normalizedCategory('weapon'), 'weapon');
    });

    test('returns armor for armor input', () {
      expect(CustomEquipmentMapper.normalizedCategory('armor'), 'armor');
    });

    test('returns weapon for unknown categories', () {
      expect(CustomEquipmentMapper.normalizedCategory('crystal'), 'weapon');
      expect(CustomEquipmentMapper.normalizedCategory('unknown'), 'weapon');
      expect(CustomEquipmentMapper.normalizedCategory(''), 'weapon');
    });

    test('is case insensitive', () {
      expect(CustomEquipmentMapper.normalizedCategory('WEAPON'), 'weapon');
      expect(CustomEquipmentMapper.normalizedCategory('Armor'), 'armor');
      expect(CustomEquipmentMapper.normalizedCategory(' Weapon '), 'weapon');
    });
  });
}
