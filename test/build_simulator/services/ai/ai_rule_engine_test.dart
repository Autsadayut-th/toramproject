import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/build_simulator/services/ai/ai_models.dart';
import 'package:toramonline/build_simulator/services/ai/ai_rule_engine.dart';
import 'package:toramonline/build_simulator/services/build_rule_set_service.dart';
import 'package:toramonline/equipment_library/models/equipment_library_item.dart';

void main() {
  const AiRuleEngine engine = AiRuleEngine();

  AiBuildInput makeInput({
    int level = 100,
    String? mainWeaponId = 'main',
    BuildRuleSet? ruleSet,
    Map<String, List<String>> crystalKeysByEquipment =
        const <String, List<String>>{},
  }) {
    return AiBuildInput(
      summary: const <String, num>{
        'ATK': 500,
        'MATK': 200,
        'DEF': 100,
        'MDEF': 100,
        'STR': 200,
        'DEX': 100,
        'INT': 50,
        'AGI': 100,
        'VIT': 50,
        'ASPD': 1000,
        'CSPD': 500,
        'FLEE': 200,
        'CritRate': 100,
        'PhysicalPierce': 20,
        'MagicPierce': 10,
        'ElementPierce': 0,
        'Accuracy': 300,
        'Stability': 70,
        'HP': 5000,
        'MP': 500,
      },
      character: const <String, dynamic>{
        'STR': 200,
        'DEX': 100,
        'INT': 50,
        'AGI': 100,
        'VIT': 50,
      },
      level: level,
      personalStatType: 'CRT',
      personalStatValue: 0,
      equipmentSlots: AiEquipmentSlots(
        mainWeaponId: mainWeaponId,
        subWeaponId: null,
        armorId: 'armor',
        helmetId: 'helmet',
        ringId: 'ring',
        enhanceMain: 7,
        enhanceArmor: 5,
        enhanceHelmet: 5,
        enhanceRing: 3,
      ),
      equippedItems: const <EquipmentLibraryItem>[],
      equippedCrystalStats: const <EquipmentStat>[],
      crystalKeysByEquipment: crystalKeysByEquipment,
      crystalUpgradeFromByKey: const <String, String?>{},
      normalizedMainWeaponType: '1H_SWORD',
      ruleSet: ruleSet,
    );
  }

  test('returns empty list when ruleSet is null', () {
    final AiBuildContext context =
        AiBuildContext.fromInput(makeInput(ruleSet: null));
    final List<String> result = engine.evaluate(context);
    expect(result, isEmpty);
  });

  test('detects no weapon element at high level when element rules exist', () {
    final BuildRuleSet ruleSet = BuildRuleSet(
      buildRules: const <String, dynamic>{},
      buildEvaluationRules: const <String, dynamic>{},
      combatRules: const <String, dynamic>{},
      crystaSlotRules: const <String, dynamic>{},
      elementRules: const <String, dynamic>{
        'element_system': <String, dynamic>{
          'damage_bonus': 0.25,
          'element_advantage': <String, dynamic>{
            'fire': 'earth',
            'water': 'fire',
            'wind': 'water',
            'earth': 'wind',
          },
        },
      },
      statScalingRules: const <String, dynamic>{},
      refineRules: const <String, dynamic>{},
    );

    final AiBuildContext context =
        AiBuildContext.fromInput(makeInput(ruleSet: ruleSet, level: 100));
    final List<String> result = engine.evaluate(context);

    expect(result, isNotEmpty);
    expect(
      result.any((String r) => r.contains('element')),
      isTrue,
    );
  });

  test('skips element check when level is below 60', () {
    final BuildRuleSet ruleSet = BuildRuleSet(
      buildRules: const <String, dynamic>{},
      buildEvaluationRules: const <String, dynamic>{},
      combatRules: const <String, dynamic>{},
      crystaSlotRules: const <String, dynamic>{},
      elementRules: const <String, dynamic>{
        'element_system': <String, dynamic>{
          'damage_bonus': 0.25,
          'element_advantage': <String, dynamic>{
            'fire': 'earth',
          },
        },
      },
      statScalingRules: const <String, dynamic>{},
      refineRules: const <String, dynamic>{},
    );

    final AiBuildContext context =
        AiBuildContext.fromInput(makeInput(ruleSet: ruleSet, level: 30));
    final List<String> result = engine.evaluate(context);

    expect(
      result.any((String r) => r.contains('element')),
      isFalse,
    );
  });

  test('detects duplicate crysta in same equipment', () {
    final BuildRuleSet ruleSet = BuildRuleSet(
      buildRules: const <String, dynamic>{},
      buildEvaluationRules: const <String, dynamic>{},
      combatRules: const <String, dynamic>{},
      crystaSlotRules: const <String, dynamic>{
        'crysta_slot_rules': <String, dynamic>{
          'check_scope': 'same_equipment_only',
          'no_duplicate_crysta_in_same_equipment': true,
          'no_same_upgrade_group_in_same_equipment': false,
        },
      },
      elementRules: const <String, dynamic>{},
      statScalingRules: const <String, dynamic>{},
      refineRules: const <String, dynamic>{},
    );

    final AiBuildContext context = AiBuildContext.fromInput(
      makeInput(
        ruleSet: ruleSet,
        crystalKeysByEquipment: const <String, List<String>>{
          'Main Weapon': <String>['crystal_a', 'crystal_a'],
        },
      ),
    );
    final List<String> result = engine.evaluate(context);

    expect(
      result.any((String r) => r.contains('Duplicate crysta')),
      isTrue,
    );
  });
}
