import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/build_simulator/services/build_rule_set_service.dart';

void main() {
  BuildRuleSet createRuleSet({
    Map<String, dynamic> buildRules = const <String, dynamic>{},
    Map<String, dynamic> buildEvaluationRules = const <String, dynamic>{},
    Map<String, dynamic> combatRules = const <String, dynamic>{},
    Map<String, dynamic> crystaSlotRules = const <String, dynamic>{},
    Map<String, dynamic> elementRules = const <String, dynamic>{},
    Map<String, dynamic> statScalingRules = const <String, dynamic>{},
    Map<String, dynamic> refineRules = const <String, dynamic>{},
  }) {
    return BuildRuleSet(
      buildRules: buildRules,
      buildEvaluationRules: buildEvaluationRules,
      combatRules: combatRules,
      crystaSlotRules: crystaSlotRules,
      elementRules: elementRules,
      statScalingRules: statScalingRules,
      refineRules: refineRules,
    );
  }

  group('BuildRuleSet getters with empty rules', () {
    late BuildRuleSet ruleSet;

    setUp(() {
      ruleSet = createRuleSet();
    });

    test('physicalCritTarget falls back to 100', () {
      expect(ruleSet.physicalCritTarget, 100);
    });

    test('magicStaffCritRecommended falls back to 200', () {
      expect(ruleSet.magicStaffCritRecommended, 200);
    });

    test('physicalPierceMinimum falls back to 15', () {
      expect(ruleSet.physicalPierceMinimum, 15);
    });

    test('magicPierceMinimum falls back to 15', () {
      expect(ruleSet.magicPierceMinimum, 15);
    });

    test('magicMpRecommended falls back to 300', () {
      expect(ruleSet.magicMpRecommended, 300);
    });

    test('elementDamageBonus returns 0 with no rules', () {
      expect(ruleSet.elementDamageBonus, 0.0);
    });

    test('elementAdvantageMap returns empty map', () {
      expect(ruleSet.elementAdvantageMap, isEmpty);
    });

    test('criticalDamageBase falls back to 150', () {
      expect(ruleSet.criticalDamageBase, 150);
    });

    test('criticalDamageSoftCap falls back to 300', () {
      expect(ruleSet.criticalDamageSoftCap, 300);
    });

    test('noDuplicateCrystaInSameEquipment defaults to false', () {
      expect(ruleSet.noDuplicateCrystaInSameEquipment, isFalse);
    });

    test('noSameUpgradeGroupInSameEquipment defaults to false', () {
      expect(ruleSet.noSameUpgradeGroupInSameEquipment, isFalse);
    });

    test('crystaCheckScope returns empty string', () {
      expect(ruleSet.crystaCheckScope, '');
    });
  });

  group('BuildRuleSet with populated rules', () {
    test('physicalCritTarget reads from combat rules', () {
      final ruleSet = createRuleSet(
        combatRules: {
          'critical_system': {'physical_target': 80},
        },
      );
      expect(ruleSet.physicalCritTarget, 80);
    });

    test('elementAdvantageMap parses element relationships', () {
      final ruleSet = createRuleSet(
        elementRules: {
          'element_system': {
            'element_advantage': {
              'fire': 'earth',
              'water': 'fire',
              'earth': 'wind',
              'wind': 'water',
            },
          },
        },
      );
      final map = ruleSet.elementAdvantageMap;
      expect(map['fire'], 'earth');
      expect(map['water'], 'fire');
      expect(map.length, 4);
    });

    test('elementDamageBonus reads from element rules', () {
      final ruleSet = createRuleSet(
        elementRules: {
          'element_system': {'damage_bonus': 1.5},
        },
      );
      expect(ruleSet.elementDamageBonus, 1.5);
    });

    test('noDuplicateCrystaInSameEquipment reads true', () {
      final ruleSet = createRuleSet(
        crystaSlotRules: {
          'crysta_slot_rules': {'no_duplicate_crysta_in_same_equipment': true},
        },
      );
      expect(ruleSet.noDuplicateCrystaInSameEquipment, isTrue);
    });

    test('crystaCheckScope reads string value', () {
      final ruleSet = createRuleSet(
        crystaSlotRules: {
          'crysta_slot_rules': {'check_scope': 'per_equipment'},
        },
      );
      expect(ruleSet.crystaCheckScope, 'per_equipment');
    });
  });

  group('BuildRuleSet build type lookups', () {
    test('buildNameForId returns name from build_types', () {
      final ruleSet = createRuleSet(
        buildRules: {
          'build_types': [
            {'id': 'physical', 'name': 'Physical Build'},
            {'id': 'magic', 'name': 'Magic Build'},
          ],
        },
      );
      expect(ruleSet.buildNameForId('physical'), 'Physical Build');
      expect(ruleSet.buildNameForId('magic'), 'Magic Build');
    });

    test('buildNameForId returns id when not found', () {
      final ruleSet = createRuleSet();
      expect(ruleSet.buildNameForId('unknown'), 'unknown');
    });

    test('buildNameForId is case insensitive', () {
      final ruleSet = createRuleSet(
        buildRules: {
          'build_types': [
            {'id': 'PHYSICAL', 'name': 'Physical Build'},
          ],
        },
      );
      expect(ruleSet.buildNameForId('physical'), 'Physical Build');
    });

    test('priorityStatsForBuild returns stats list', () {
      final ruleSet = createRuleSet(
        buildRules: {
          'build_types': [
            {
              'id': 'physical',
              'priority_stats': ['ATK', 'CritRate', 'PhysicalPierce'],
            },
          ],
        },
      );
      expect(ruleSet.priorityStatsForBuild('physical'), [
        'ATK',
        'CritRate',
        'PhysicalPierce',
      ]);
    });

    test('priorityStatsForBuild returns empty for missing build', () {
      final ruleSet = createRuleSet();
      expect(ruleSet.priorityStatsForBuild('nonexistent'), isEmpty);
    });
  });

  group('BuildRuleSet refine formulas', () {
    test('refinePercentForLevel returns squared fallback when no formula', () {
      final ruleSet = createRuleSet();
      expect(ruleSet.refinePercentForLevel(0), 0.0);
      expect(ruleSet.refinePercentForLevel(5), 25.0);
      expect(ruleSet.refinePercentForLevel(10), 100.0);
    });

    test('refineFlatForLevel returns level as fallback when no formula', () {
      final ruleSet = createRuleSet();
      expect(ruleSet.refineFlatForLevel(0), 0.0);
      expect(ruleSet.refineFlatForLevel(5), 5.0);
      expect(ruleSet.refineFlatForLevel(10), 10.0);
    });

    test('refinePercentForLevel clamps to 0-15', () {
      final ruleSet = createRuleSet();
      expect(ruleSet.refinePercentForLevel(-5), 0.0);
      expect(ruleSet.refinePercentForLevel(20), 225.0);
    });

    test('refine formula with expression', () {
      final ruleSet = createRuleSet(
        refineRules: {
          'formula': {'percent': 'refine_level^2', 'flat': 'refine_level*2'},
        },
      );
      expect(ruleSet.refinePercentForLevel(5), 25.0);
      expect(ruleSet.refineFlatForLevel(5), 10.0);
    });
  });

  group('BuildRuleSet weapon scaling', () {
    test('weaponScalingForWeapon returns empty for missing weapon', () {
      final ruleSet = createRuleSet();
      expect(ruleSet.weaponScalingForWeapon('STAFF'), isEmpty);
    });

    test('weaponScalingForWeapon reads matching entry', () {
      final ruleSet = createRuleSet(
        statScalingRules: {
          'weapon_scaling': {
            'staff': {'matk_multiplier': 1.5},
          },
        },
      );
      final scaling = ruleSet.weaponScalingForWeapon('staff');
      expect(scaling['matk_multiplier'], 1.5);
    });
  });
}
