import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/build_simulator/models/build_snapshot.dart';

void main() {
  group('BuildEquipmentSnapshot', () {
    test('default values are applied when no arguments given', () {
      const snapshot = BuildEquipmentSnapshot();
      expect(snapshot.mainWeaponId, isNull);
      expect(snapshot.enhMain, 0);
      expect(snapshot.mainCrystal1, isNull);
      expect(snapshot.mainCrystal2, isNull);
      expect(snapshot.subWeaponId, isNull);
      expect(snapshot.enhSub, 0);
      expect(snapshot.armorId, isNull);
      expect(snapshot.armorMode, 'normal');
      expect(snapshot.enhArmor, 0);
      expect(snapshot.armorCrystal1, isNull);
      expect(snapshot.armorCrystal2, isNull);
      expect(snapshot.helmetId, isNull);
      expect(snapshot.enhHelmet, 0);
      expect(snapshot.helmetCrystal1, isNull);
      expect(snapshot.helmetCrystal2, isNull);
      expect(snapshot.ringId, isNull);
      expect(snapshot.enhRing, 0);
      expect(snapshot.ringCrystal1, isNull);
      expect(snapshot.ringCrystal2, isNull);
    });

    test('stores all equipment slots', () {
      const snapshot = BuildEquipmentSnapshot(
        mainWeaponId: 'sword_001',
        enhMain: 15,
        mainCrystal1: 'crystal_a',
        mainCrystal2: 'crystal_b',
        subWeaponId: 'shield_001',
        enhSub: 5,
        armorId: 'armor_001',
        armorMode: 'heavy',
        enhArmor: 10,
        armorCrystal1: 'crystal_c',
        armorCrystal2: 'crystal_d',
        helmetId: 'helmet_001',
        enhHelmet: 3,
        helmetCrystal1: 'crystal_e',
        helmetCrystal2: 'crystal_f',
        ringId: 'ring_001',
        enhRing: 7,
        ringCrystal1: 'crystal_g',
        ringCrystal2: 'crystal_h',
      );
      expect(snapshot.mainWeaponId, 'sword_001');
      expect(snapshot.enhMain, 15);
      expect(snapshot.armorMode, 'heavy');
      expect(snapshot.ringCrystal2, 'crystal_h');
    });
  });

  group('BuildGachaSnapshot', () {
    test('default values are empty strings', () {
      const gacha = BuildGachaSnapshot();
      expect(gacha.gacha1Stat1, '');
      expect(gacha.gacha2Stat2, '');
      expect(gacha.gacha3Stat3, '');
    });

    test('stores all nine gacha stats', () {
      const gacha = BuildGachaSnapshot(
        gacha1Stat1: 'ATK+5%',
        gacha1Stat2: 'CritRate+10',
        gacha1Stat3: 'HP+200',
        gacha2Stat1: 'MATK+5%',
        gacha2Stat2: 'DEF+50',
        gacha2Stat3: 'MDEF+50',
        gacha3Stat1: 'ASPD+300',
        gacha3Stat2: 'CSPD+300',
        gacha3Stat3: 'Accuracy+20',
      );
      expect(gacha.gacha1Stat1, 'ATK+5%');
      expect(gacha.gacha3Stat3, 'Accuracy+20');
    });
  });

  group('BuildSnapshot', () {
    test('stores all required fields', () {
      const equipment = BuildEquipmentSnapshot(mainWeaponId: 'w1');
      const gacha = BuildGachaSnapshot(gacha1Stat1: 'ATK+5%');
      final snapshot = BuildSnapshot(
        name: 'Test Build',
        character: const <String, dynamic>{
          'STR': 255,
          'DEX': 200,
          'INT': 1,
          'AGI': 1,
          'VIT': 1,
        },
        level: 240,
        totalStatPoints: 459,
        personalStatType: 'STR',
        personalStatValue: 50,
        equipment: equipment,
        gacha: gacha,
        isCharacterStatsExpanded: true,
        isMainWeaponExpanded: false,
        isSubWeaponExpanded: false,
        isArmorExpanded: false,
        isHelmetExpanded: false,
        isRingExpanded: false,
        isGachaExpanded: false,
        summary: const <String, num>{'ATK': 3000, 'DEF': 500},
      );
      expect(snapshot.name, 'Test Build');
      expect(snapshot.level, 240);
      expect(snapshot.character['STR'], 255);
      expect(snapshot.equipment.mainWeaponId, 'w1');
      expect(snapshot.gacha.gacha1Stat1, 'ATK+5%');
      expect(snapshot.summary['ATK'], 3000);
      expect(snapshot.isCharacterStatsExpanded, isTrue);
      expect(snapshot.isMainWeaponExpanded, isFalse);
    });
  });
}
