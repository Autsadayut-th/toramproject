import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/equipment_library/models/equipment_library_item.dart';

void main() {
  group('EquipmentLibraryItem.fromJson', () {
    test('normalizes element stat key and value from legacy data', () {
      final item = EquipmentLibraryItem.fromJson(<String, dynamic>{
        'id': '10',
        'name': 'Element Sword',
        'type': '1h_sword',
        'stats': <Map<String, dynamic>>[
          <String, dynamic>{'stat_key': 'element', 'value': 'fire'},
          <String, dynamic>{'key': 'critical_rate_pct', 'value': '5'},
        ],
      });

      expect(item.id, 10);
      expect(item.key, 'element_sword_10');
      expect(item.stats.length, 2);
      expect(item.stats.first.statKey, 'fire_element');
      expect(item.stats.first.value, 1);
      expect(item.stats[1].statKey, 'critical_rate');
      expect(item.stats[1].valueType, 'percent');
      expect(item.stats[1].value, 5);
    });

    test('builds base stats and keeps only valid obtained_from rows', () {
      final item = EquipmentLibraryItem.fromJson(<String, dynamic>{
        'id': 11,
        'key': 'armor_11',
        'display': <String, dynamic>{'name': 'Armor 11', 'color': 'green'},
        'type': 'armor',
        'base': <String, dynamic>{'def': '100', 'mdef': 20, 'stability': 15},
        'obtained_from': <dynamic>[
          <String, dynamic>{'monster': 'Boss A', 'map': 'Map A'},
          <String, dynamic>{'monster': 'Boss A', 'map': 'Map A'},
          <String, dynamic>{'monster': '-', 'map': '-'},
          <String, dynamic>{'name': 'NPC B', 'location': 'Town'},
        ],
      });

      expect(item.name, 'Armor 11');
      expect(item.color, 'green');
      expect(item.stats.any((EquipmentStat s) => s.statKey == 'def'), isTrue);
      expect(item.stats.any((EquipmentStat s) => s.statKey == 'mdef'), isTrue);
      expect(
        item.stats.any((EquipmentStat s) => s.statKey == 'stability'),
        isTrue,
      );
      expect(item.obtainedFrom.length, 2);
      expect(item.obtainedFrom.first.source, 'Boss A');
      expect(item.obtainedFrom.last.source, 'NPC B');
    });
  });

  group('EquipmentStatCondition.fromDynamic', () {
    test('returns lowercase condition values', () {
      final EquipmentStat stat = EquipmentStat.fromJson(<String, dynamic>{
        'stat_key': 'atk',
        'value': 10,
        'value_type': 'flat',
        'condition': <String, dynamic>{
          'armor': 'LIGHT',
          'weapon_required': 'KATANA',
        },
      });

      expect(stat.condition, isNotNull);
      expect(stat.condition!.armorState, 'light');
      expect(stat.condition!.weaponRequired, 'katana');
      expect(stat.condition!.isEmpty, isFalse);
    });
  });
}
