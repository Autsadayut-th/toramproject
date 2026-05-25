import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/custom_equipment/models/custom_equipment_item.dart';
import 'package:toramonline/custom_equipment/models/custom_equipment_stat.dart';

void main() {
  final DateTime fixedDate = DateTime.utc(2025, 1, 1);

  CustomEquipmentItem createItem({
    String id = 'item_1',
    String key = 'custom_sword',
    String name = 'Custom Sword',
    String category = 'weapon',
    String type = '1h_sword',
    List<CustomEquipmentStat> stats = const <CustomEquipmentStat>[],
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CustomEquipmentItem(
      id: id,
      key: key,
      name: name,
      category: category,
      type: type,
      stats: stats,
      createdAt: createdAt ?? fixedDate,
      updatedAt: updatedAt ?? fixedDate,
    );
  }

  group('CustomEquipmentItem.isValid', () {
    test('returns true for fully populated item', () {
      expect(createItem().isValid, isTrue);
    });

    test('returns false when id is empty', () {
      expect(createItem(id: '').isValid, isFalse);
    });

    test('returns false when key is empty', () {
      expect(createItem(key: '').isValid, isFalse);
    });

    test('returns false when name is empty', () {
      expect(createItem(name: '').isValid, isFalse);
    });

    test('returns false when category is empty', () {
      expect(createItem(category: '').isValid, isFalse);
    });

    test('returns false when type is empty', () {
      expect(createItem(type: '').isValid, isFalse);
    });

    test('returns false for whitespace-only id', () {
      expect(createItem(id: '   ').isValid, isFalse);
    });
  });

  group('CustomEquipmentItem.fromJson', () {
    test('parses complete JSON with stats', () {
      final item = CustomEquipmentItem.fromJson({
        'id': 'item_1',
        'key': 'custom_sword',
        'name': 'Custom Sword',
        'category': 'weapon',
        'type': '1h_sword',
        'stats': [
          {'statKey': 'ATK', 'value': 100, 'valueType': 'flat'},
        ],
        'createdAt': '2025-01-01T00:00:00.000Z',
        'updatedAt': '2025-01-01T00:00:00.000Z',
        'imageAssetPath': 'assets/custom.png',
        'color': 'red',
        'notes': 'Test notes',
        'isFavorite': true,
        'source': 'import',
      });
      expect(item.id, 'item_1');
      expect(item.key, 'custom_sword');
      expect(item.name, 'Custom Sword');
      expect(item.stats.length, 1);
      expect(item.stats.first.statKey, 'ATK');
      expect(item.imageAssetPath, 'assets/custom.png');
      expect(item.color, 'red');
      expect(item.notes, 'Test notes');
      expect(item.isFavorite, isTrue);
      expect(item.source, 'import');
    });

    test('handles missing optional fields with defaults', () {
      final item = CustomEquipmentItem.fromJson(<String, dynamic>{});
      expect(item.id, '');
      expect(item.key, '');
      expect(item.name, '');
      expect(item.category, '');
      expect(item.type, '');
      expect(item.stats, isEmpty);
      expect(item.imageAssetPath, '');
      expect(item.color, 'custom');
      expect(item.notes, isNull);
      expect(item.isFavorite, isFalse);
      expect(item.source, 'custom');
    });

    test('handles null stats array', () {
      final item = CustomEquipmentItem.fromJson({
        'id': 'x',
        'key': 'y',
        'name': 'z',
        'category': 'weapon',
        'type': '1h_sword',
        'stats': null,
      });
      expect(item.stats, isEmpty);
    });

    test('handles empty notes as null', () {
      final item = CustomEquipmentItem.fromJson({'id': 'x', 'notes': ''});
      expect(item.notes, isNull);
    });

    test('handles whitespace notes as null', () {
      final item = CustomEquipmentItem.fromJson({'id': 'x', 'notes': '   '});
      expect(item.notes, isNull);
    });

    test('trims string fields', () {
      final item = CustomEquipmentItem.fromJson({
        'id': '  item_1  ',
        'key': '  key  ',
        'name': '  name  ',
      });
      expect(item.id, 'item_1');
      expect(item.key, 'key');
      expect(item.name, 'name');
    });
  });

  group('CustomEquipmentItem.toJson', () {
    test('serializes all fields', () {
      final item = createItem(
        stats: const [CustomEquipmentStat(statKey: 'ATK', value: 100)],
      );
      final json = item.toJson();
      expect(json['id'], 'item_1');
      expect(json['key'], 'custom_sword');
      expect(json['stats'], isList);
      expect((json['stats'] as List).length, 1);
      expect(json['createdAt'], isA<String>());
      expect(json['updatedAt'], isA<String>());
    });

    test('round-trips through fromJson', () {
      final original = createItem(
        stats: const [
          CustomEquipmentStat(statKey: 'DEF', value: 50, valueType: 'percent'),
        ],
      );
      final json = original.toJson();
      final restored = CustomEquipmentItem.fromJson(json);
      expect(restored.id, original.id);
      expect(restored.key, original.key);
      expect(restored.name, original.name);
      expect(restored.category, original.category);
      expect(restored.type, original.type);
      expect(restored.stats.length, original.stats.length);
      expect(restored.stats.first.statKey, 'DEF');
      expect(restored.stats.first.value, 50);
    });
  });

  group('CustomEquipmentItem.copyWith', () {
    test('changes specified fields', () {
      final item = createItem();
      final copy = item.copyWith(name: 'New Name', isFavorite: true);
      expect(copy.name, 'New Name');
      expect(copy.isFavorite, isTrue);
      expect(copy.id, item.id);
    });

    test('can set notes to null explicitly', () {
      final item = createItem();
      final withNotes = item.copyWith(notes: 'hello');
      expect(withNotes.notes, 'hello');
      final withoutNotes = withNotes.copyWith(notes: null);
      expect(withoutNotes.notes, isNull);
    });

    test('preserves notes when not specified', () {
      final item = createItem();
      final withNotes = item.copyWith(notes: 'keep me');
      final copy = withNotes.copyWith(name: 'other');
      expect(copy.notes, 'keep me');
    });
  });
}
