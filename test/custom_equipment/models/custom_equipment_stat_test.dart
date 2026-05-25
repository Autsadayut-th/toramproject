import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/custom_equipment/models/custom_equipment_stat.dart';

void main() {
  group('CustomEquipmentStat', () {
    test('constructor stores fields', () {
      const stat = CustomEquipmentStat(
        statKey: 'ATK',
        value: 100,
        valueType: 'flat',
      );
      expect(stat.statKey, 'ATK');
      expect(stat.value, 100);
      expect(stat.valueType, 'flat');
    });

    test('default valueType is flat', () {
      const stat = CustomEquipmentStat(statKey: 'DEF', value: 50);
      expect(stat.valueType, 'flat');
    });

    test('isValid returns true for non-empty statKey', () {
      const stat = CustomEquipmentStat(statKey: 'ATK', value: 10);
      expect(stat.isValid, isTrue);
    });

    test('isValid returns false for empty statKey', () {
      const stat = CustomEquipmentStat(statKey: '', value: 10);
      expect(stat.isValid, isFalse);
    });

    test('isValid returns false for whitespace-only statKey', () {
      const stat = CustomEquipmentStat(statKey: '  ', value: 10);
      expect(stat.isValid, isFalse);
    });
  });

  group('CustomEquipmentStat.fromJson', () {
    test('parses complete JSON', () {
      final stat = CustomEquipmentStat.fromJson({
        'statKey': 'ATK',
        'value': 150,
        'valueType': 'percent',
      });
      expect(stat.statKey, 'ATK');
      expect(stat.value, 150);
      expect(stat.valueType, 'percent');
    });

    test('handles missing keys with defaults', () {
      final stat = CustomEquipmentStat.fromJson(<String, dynamic>{});
      expect(stat.statKey, '');
      expect(stat.value, 0);
      expect(stat.valueType, 'flat');
    });

    test('parses string values as numbers', () {
      final stat = CustomEquipmentStat.fromJson({
        'statKey': 'DEF',
        'value': '42',
      });
      expect(stat.value, 42);
    });

    test('handles non-numeric value strings gracefully', () {
      final stat = CustomEquipmentStat.fromJson({
        'statKey': 'DEF',
        'value': 'abc',
      });
      expect(stat.value, 0);
    });

    test('handles null value', () {
      final stat = CustomEquipmentStat.fromJson({
        'statKey': 'HP',
        'value': null,
      });
      expect(stat.value, 0);
    });

    test('trims whitespace from statKey', () {
      final stat = CustomEquipmentStat.fromJson({
        'statKey': '  ATK  ',
        'value': 10,
      });
      expect(stat.statKey, 'ATK');
    });
  });

  group('CustomEquipmentStat.toJson', () {
    test('round-trips through fromJson', () {
      const original = CustomEquipmentStat(
        statKey: 'MATK',
        value: 200,
        valueType: 'percent',
      );
      final json = original.toJson();
      final restored = CustomEquipmentStat.fromJson(json);
      expect(restored.statKey, original.statKey);
      expect(restored.value, original.value);
      expect(restored.valueType, original.valueType);
    });
  });

  group('CustomEquipmentStat.copyWith', () {
    test('copies with changed fields', () {
      const original = CustomEquipmentStat(
        statKey: 'ATK',
        value: 100,
        valueType: 'flat',
      );
      final copy = original.copyWith(value: 200, valueType: 'percent');
      expect(copy.statKey, 'ATK');
      expect(copy.value, 200);
      expect(copy.valueType, 'percent');
    });

    test('preserves unchanged fields', () {
      const original = CustomEquipmentStat(
        statKey: 'DEF',
        value: 50,
        valueType: 'flat',
      );
      final copy = original.copyWith();
      expect(copy.statKey, 'DEF');
      expect(copy.value, 50);
      expect(copy.valueType, 'flat');
    });
  });
}
