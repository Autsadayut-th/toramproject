import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/build_simulator/services/build_weapon_rule_service.dart';

void main() {
  group('BuildWeaponRuleConfig', () {
    test('stores weapon type aliases', () {
      const config = BuildWeaponRuleConfig(
        weaponTypeAlias: {'1h_sword': 'One Hand Sword', 'staff': 'Staff'},
        subWeaponTypeAlias: {'shield': 'Shield', 'arrow': 'Arrow'},
        mainToAllowedSubTypes: {
          '1h_sword': ['shield', 'arrow'],
          'bow': ['arrow'],
        },
      );
      expect(config.weaponTypeAlias['1h_sword'], 'One Hand Sword');
      expect(config.subWeaponTypeAlias['shield'], 'Shield');
      expect(config.mainToAllowedSubTypes['1h_sword'], ['shield', 'arrow']);
      expect(config.mainToAllowedSubTypes['bow'], ['arrow']);
    });

    test('handles empty maps', () {
      const config = BuildWeaponRuleConfig(
        weaponTypeAlias: {},
        subWeaponTypeAlias: {},
        mainToAllowedSubTypes: {},
      );
      expect(config.weaponTypeAlias, isEmpty);
      expect(config.subWeaponTypeAlias, isEmpty);
      expect(config.mainToAllowedSubTypes, isEmpty);
    });
  });
}
