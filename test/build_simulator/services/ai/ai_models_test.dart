import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/build_simulator/services/ai/ai_models.dart';
import 'package:toramonline/equipment_library/models/equipment_library_item.dart';

void main() {
  group('AiEquipmentSlots.missingSlotLabels', () {
    test('returns all labels when every slot is empty', () {
      const slots = AiEquipmentSlots(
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
      expect(slots.missingSlotLabels(), [
        'Main Weapon',
        'Sub Weapon',
        'Armor',
        'Helmet',
        'Ring',
      ]);
    });

    test('returns empty list when all slots filled', () {
      const slots = AiEquipmentSlots(
        mainWeaponId: 'w1',
        subWeaponId: 's1',
        armorId: 'a1',
        helmetId: 'h1',
        ringId: 'r1',
        enhanceMain: 0,
        enhanceArmor: 0,
        enhanceHelmet: 0,
        enhanceRing: 0,
      );
      expect(slots.missingSlotLabels(), isEmpty);
    });

    test('treats whitespace-only ids as empty', () {
      const slots = AiEquipmentSlots(
        mainWeaponId: '  ',
        subWeaponId: 'ok',
        armorId: '',
        helmetId: 'h1',
        ringId: null,
        enhanceMain: 0,
        enhanceArmor: 0,
        enhanceHelmet: 0,
        enhanceRing: 0,
      );
      expect(slots.missingSlotLabels(), ['Main Weapon', 'Armor', 'Ring']);
    });
  });

  group('AiBuildContext static helpers', () {
    test('read returns 0 for null', () {
      expect(AiBuildContext.read(null), 0);
    });

    test('read handles num values', () {
      expect(AiBuildContext.read(42), 42);
      expect(AiBuildContext.read(3.14), 3.14);
    });

    test('read parses numeric strings', () {
      expect(AiBuildContext.read('100'), 100);
      expect(AiBuildContext.read(' 3.5 '), 3.5);
    });

    test('read returns 0 for non-numeric strings', () {
      expect(AiBuildContext.read('abc'), 0);
    });

    test('isEmpty returns true for null and empty/whitespace', () {
      expect(AiBuildContext.isEmpty(null), isTrue);
      expect(AiBuildContext.isEmpty(''), isTrue);
      expect(AiBuildContext.isEmpty('  '), isTrue);
    });

    test('isEmpty returns false for non-empty string', () {
      expect(AiBuildContext.isEmpty('x'), isFalse);
    });

    test('highestCharacterStat picks STR as highest', () {
      final result = AiBuildContext.highestCharacterStat({
        'STR': 255,
        'DEX': 200,
        'INT': 1,
        'AGI': 1,
        'VIT': 1,
      });
      expect(result, 'STR');
    });

    test('highestCharacterStat picks INT as highest', () {
      final result = AiBuildContext.highestCharacterStat({
        'STR': 1,
        'DEX': 1,
        'INT': 255,
        'AGI': 1,
        'VIT': 1,
      });
      expect(result, 'INT');
    });

    test('highestCharacterStat defaults to STR when all equal', () {
      final result = AiBuildContext.highestCharacterStat({
        'STR': 100,
        'DEX': 100,
        'INT': 100,
        'AGI': 100,
        'VIT': 100,
      });
      expect(result, 'STR');
    });

    test('normalizeWeaponTypeKey handles aliases', () {
      expect(
        AiBuildContext.normalizeWeaponTypeKey('One Hand Sword'),
        '1H_SWORD',
      );
      expect(
        AiBuildContext.normalizeWeaponTypeKey('Two Hand Sword'),
        '2H_SWORD',
      );
      expect(AiBuildContext.normalizeWeaponTypeKey('barehand'), 'BARE_HAND');
      expect(AiBuildContext.normalizeWeaponTypeKey('knuckle'), 'KNUCKLES');
      expect(
        AiBuildContext.normalizeWeaponTypeKey('MagicDevice'),
        'MAGIC_DEVICE',
      );
    });

    test('normalizeWeaponTypeKey passes through normal types', () {
      expect(AiBuildContext.normalizeWeaponTypeKey('STAFF'), 'STAFF');
      expect(AiBuildContext.normalizeWeaponTypeKey('bow'), 'BOW');
      expect(AiBuildContext.normalizeWeaponTypeKey('KATANA'), 'KATANA');
    });

    test('normalizeWeaponTypeKey returns empty for empty input', () {
      expect(AiBuildContext.normalizeWeaponTypeKey(''), '');
      expect(AiBuildContext.normalizeWeaponTypeKey('  '), '');
    });

    test('mapRulePriorityStatToDataKey maps known keys', () {
      expect(AiBuildContext.mapRulePriorityStatToDataKey('atk_percent'), 'atk');
      expect(AiBuildContext.mapRulePriorityStatToDataKey('atk_flat'), 'atk');
      expect(
        AiBuildContext.mapRulePriorityStatToDataKey('matk_percent'),
        'matk',
      );
      expect(AiBuildContext.mapRulePriorityStatToDataKey('max_mp'), 'maxmp');
      expect(AiBuildContext.mapRulePriorityStatToDataKey('max_hp'), 'maxhp');
      expect(AiBuildContext.mapRulePriorityStatToDataKey('cast_speed'), 'cspd');
    });

    test('mapRulePriorityStatToDataKey returns normalized for unknown', () {
      expect(
        AiBuildContext.mapRulePriorityStatToDataKey('crit_rate'),
        'crit_rate',
      );
      expect(AiBuildContext.mapRulePriorityStatToDataKey('DEF'), 'def');
    });
  });

  group('AiBuildContext instance methods', () {
    late AiBuildContext ctx;

    setUp(() {
      ctx = AiBuildContext(
        summary: const <String, num>{'ATK': 1000, 'MATK': 500},
        character: const <String, dynamic>{
          'STR': 200,
          'DEX': 100,
          'INT': 50,
          'AGI': 50,
          'VIT': 50,
        },
        level: 200,
        personalStatType: 'STR',
        personalStatValue: 50,
        equipmentSlots: const AiEquipmentSlots(
          mainWeaponId: 'w1',
          subWeaponId: 's1',
          armorId: 'a1',
          helmetId: 'h1',
          ringId: 'r1',
          enhanceMain: 0,
          enhanceArmor: 0,
          enhanceHelmet: 0,
          enhanceRing: 0,
        ),
        equippedItems: const <EquipmentLibraryItem>[],
        equippedCrystalStats: <EquipmentStat>[
          const EquipmentStat(statKey: 'ATK', value: 50, valueType: 'flat'),
          const EquipmentStat(
            statKey: 'fire_element',
            value: 5,
            valueType: 'flat',
          ),
        ],
        combinedStats: <EquipmentStat>[
          const EquipmentStat(statKey: 'ATK', value: 50, valueType: 'flat'),
          const EquipmentStat(
            statKey: 'fire_element',
            value: 5,
            valueType: 'flat',
          ),
          const EquipmentStat(statKey: 'DEF', value: 100, valueType: 'flat'),
        ],
        crystalKeysByEquipment: const <String, List<String>>{},
        crystalUpgradeFromByKey: const <String, String?>{},
        normalizedMainWeaponType: '1H_SWORD',
        ruleSet: null,
        atk: 1000,
        matk: 500,
        def: 300,
        mdef: 200,
        critRate: 50,
        physicalPierce: 10,
        magicPierce: 5,
        stability: 80,
        accuracy: 200,
        hp: 5000,
        mp: 200,
        weaponTypeKey: '1H_SWORD',
        highestStat: 'STR',
        physicalFocus: true,
        physicalCritTarget: 70,
        physicalPierceTarget: 15,
        magicPierceTarget: 15,
        magicMpTarget: 300,
        expectedAccuracy: 220,
        expectedHp: 4700,
        expectedDefense: 520,
      );
    });

    test('hasAnyStat returns true when stat exists', () {
      expect(ctx.hasAnyStat({'ATK'}), isTrue);
    });

    test('hasAnyStat returns false for missing stat', () {
      expect(ctx.hasAnyStat({'MATK'}), isFalse);
    });

    test('hasAnyStat returns false for empty set', () {
      expect(ctx.hasAnyStat(<String>{}), isFalse);
    });

    test('sumStatValue sums matching stats', () {
      expect(ctx.sumStatValue('ATK'), 50);
      expect(ctx.sumStatValue('DEF'), 100);
    });

    test('sumStatValue returns 0 for missing stat', () {
      expect(ctx.sumStatValue('MATK'), 0);
    });

    test('equippedElements returns element keys', () {
      final elements = ctx.equippedElements();
      expect(elements, contains('fire'));
      expect(elements.length, 1);
    });

    test('resolveUpgradeRoot returns key itself with no parents', () {
      expect(ctx.resolveUpgradeRoot('crystal_a'), 'crystal_a');
    });

    test('resolveUpgradeRoot returns empty for empty key', () {
      expect(ctx.resolveUpgradeRoot(''), '');
      expect(ctx.resolveUpgradeRoot('  '), '');
    });

    test('hasDuplicateUpgradeGroup returns false for unique keys', () {
      expect(ctx.hasDuplicateUpgradeGroup(['a', 'b', 'c']), isFalse);
    });

    test('hasDuplicateUpgradeGroup returns true for duplicate keys', () {
      expect(ctx.hasDuplicateUpgradeGroup(['a', 'b', 'a']), isTrue);
    });
  });
}
