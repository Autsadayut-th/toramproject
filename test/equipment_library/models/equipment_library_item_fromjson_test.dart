import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/build_simulator/services/ai/ai_models.dart';
import 'package:toramonline/equipment_library/models/equipment_library_item.dart';

void main() {
  group('EquipmentLibraryItem.fromJson', () {
    test('parses complete equipment JSON', () {
      final EquipmentLibraryItem item = EquipmentLibraryItem.fromJson(
        const <String, dynamic>{
          'id': 1,
          'key': 'iron_sword',
          'name': 'Iron Sword',
          'type': '1H_SWORD',
          'display': <String, dynamic>{
            'name': 'Iron Sword',
            'color': 'white',
          },
          'base': <String, dynamic>{
            'atk': 50,
            'stability': 70,
          },
          'stats': <Map<String, dynamic>>[
            <String, dynamic>{
              'stat_key': 'str',
              'value': 5,
            },
          ],
        },
      );

      expect(item.id, 1);
      expect(item.key, 'iron_sword');
      expect(item.name, 'Iron Sword');
      expect(item.type, '1H_SWORD');
      expect(item.color, 'white');
      expect(item.stats, isNotEmpty);
    });

    test('generates key from name when key is absent', () {
      final EquipmentLibraryItem item = EquipmentLibraryItem.fromJson(
        const <String, dynamic>{
          'id': 42,
          'name': 'Dark Crystal Staff',
          'type': 'STAFF',
          'display': <String, dynamic>{
            'color': 'purple',
          },
        },
      );

      expect(item.key, contains('dark_crystal_staff'));
      expect(item.name, 'Dark Crystal Staff');
    });

    test('handles missing display fields gracefully', () {
      final EquipmentLibraryItem item = EquipmentLibraryItem.fromJson(
        const <String, dynamic>{
          'id': 10,
          'name': 'Test',
          'type': 'BOW',
        },
      );

      expect(item.color, 'unknown');
      expect(item.imageAssetPath, isEmpty);
      expect(item.obtainedFrom, isEmpty);
    });

    test('parses base atk and def into stats list', () {
      final EquipmentLibraryItem item = EquipmentLibraryItem.fromJson(
        const <String, dynamic>{
          'id': 5,
          'key': 'plate_armor',
          'name': 'Plate Armor',
          'type': 'ARMOR',
          'base': <String, dynamic>{
            'def': 100,
            'mdef': 50,
          },
        },
      );

      final Iterable<EquipmentStat> defStats =
          item.stats.where((EquipmentStat s) => s.statKey == 'def');
      expect(defStats, isNotEmpty);
      expect(defStats.first.value, 100);

      final Iterable<EquipmentStat> mdefStats =
          item.stats.where((EquipmentStat s) => s.statKey == 'mdef');
      expect(mdefStats, isNotEmpty);
      expect(mdefStats.first.value, 50);
    });

    test('parses upgrade from field', () {
      final EquipmentLibraryItem item = EquipmentLibraryItem.fromJson(
        const <String, dynamic>{
          'id': 7,
          'key': 'refined_sword',
          'name': 'Refined Sword',
          'type': '1H_SWORD',
          'upgrade': <String, dynamic>{
            'from': 'basic_sword',
          },
        },
      );

      expect(item.upgradeFrom, 'basic_sword');
    });

    test('handles null upgrade gracefully', () {
      final EquipmentLibraryItem item = EquipmentLibraryItem.fromJson(
        const <String, dynamic>{
          'id': 8,
          'key': 'basic_sword',
          'name': 'Basic Sword',
          'type': '1H_SWORD',
        },
      );

      expect(item.upgradeFrom, isNull);
    });
  });

  group('EquipmentStat', () {
    test('const constructor works correctly', () {
      const EquipmentStat stat = EquipmentStat(
        statKey: 'atk',
        value: 100,
        valueType: 'base',
      );

      expect(stat.statKey, 'atk');
      expect(stat.value, 100);
      expect(stat.valueType, 'base');
    });
  });

  group('AiEquipmentSlots', () {
    test('reports all missing slots when all null', () {
      const AiEquipmentSlots slots = AiEquipmentSlots(
        mainWeaponId: null,
        subWeaponId: null,
        armorId: null,
        helmetId: null,
        ringId: null,
        enhanceMain: 0,
        enhanceArmor: 0,
        enhanceHelmet: 0,
        enhanceRing: 0,
      );

      final List<String> missing = slots.missingSlotLabels();
      expect(missing, contains('Main Weapon'));
      expect(missing, contains('Sub Weapon'));
      expect(missing, contains('Armor'));
      expect(missing, contains('Helmet'));
      expect(missing, contains('Ring'));
      expect(missing, hasLength(5));
    });

    test('reports no missing slots when all filled', () {
      const AiEquipmentSlots slots = AiEquipmentSlots(
        mainWeaponId: 'main',
        subWeaponId: 'sub',
        armorId: 'armor',
        helmetId: 'helmet',
        ringId: 'ring',
        enhanceMain: 5,
        enhanceArmor: 5,
        enhanceHelmet: 5,
        enhanceRing: 5,
      );

      final List<String> missing = slots.missingSlotLabels();
      expect(missing, isEmpty);
    });
  });
}
