import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/build_simulator/services/ai/ai_build_analyzer.dart';
import 'package:toramonline/build_simulator/services/ai/ai_models.dart';
import 'package:toramonline/equipment_library/models/equipment_library_item.dart';

void main() {
  const AiBuildAnalyzer analyzer = AiBuildAnalyzer();

  AiBuildInput makeInput({
    int level = 100,
    String? mainWeaponId = 'main',
    String? subWeaponId,
    String? armorId = 'armor',
    String? helmetId = 'helmet',
    String? ringId = 'ring',
    int enhanceMain = 7,
    int enhanceArmor = 5,
    int enhanceHelmet = 5,
    int enhanceRing = 3,
    Map<String, num> summaryOverrides = const <String, num>{},
  }) {
    final Map<String, num> baseSummary = <String, num>{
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
    };
    baseSummary.addAll(summaryOverrides);

    return AiBuildInput(
      summary: baseSummary,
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
        subWeaponId: subWeaponId,
        armorId: armorId,
        helmetId: helmetId,
        ringId: ringId,
        enhanceMain: enhanceMain,
        enhanceArmor: enhanceArmor,
        enhanceHelmet: enhanceHelmet,
        enhanceRing: enhanceRing,
      ),
      equippedItems: const <EquipmentLibraryItem>[],
      equippedCrystalStats: const <EquipmentStat>[],
      crystalKeysByEquipment: const <String, List<String>>{},
      crystalUpgradeFromByKey: const <String, String?>{},
      normalizedMainWeaponType: '1H_SWORD',
      ruleSet: null,
    );
  }

  test('detects missing equipment slots', () {
    final AiBuildContext context = AiBuildContext.fromInput(
      makeInput(
        mainWeaponId: null,
        armorId: null,
        helmetId: null,
        ringId: null,
      ),
    );
    final AiBuildAnalysis result = analyzer.analyze(context);

    expect(
      result.recommendations.any((String r) => r.contains('Fill empty slots')),
      isTrue,
    );
  });

  test('recommends refining main weapon when enhance is low', () {
    final AiBuildContext context = AiBuildContext.fromInput(
      makeInput(enhanceMain: 2, level: 50),
    );
    final AiBuildAnalysis result = analyzer.analyze(context);

    expect(
      result.recommendations
          .any((String r) => r.contains('Refine Main Weapon')),
      isTrue,
    );
  });

  test('flags low stability at level 50+', () {
    final AiBuildContext context = AiBuildContext.fromInput(
      makeInput(
        level: 60,
        summaryOverrides: const <String, num>{'Stability': 30},
      ),
    );
    final AiBuildAnalysis result = analyzer.analyze(context);

    expect(
      result.recommendations.any((String r) => r.contains('Stability')),
      isTrue,
    );
    expect(result.priorityStats, contains('Stability'));
  });

  test('no refine recommendation for fully enhanced build', () {
    final AiBuildContext context = AiBuildContext.fromInput(
      makeInput(
        enhanceMain: 10,
        enhanceArmor: 10,
        enhanceHelmet: 10,
        enhanceRing: 10,
      ),
    );
    final AiBuildAnalysis result = analyzer.analyze(context);

    expect(
      result.recommendations
          .any((String r) => r.contains('Refine Main Weapon')),
      isFalse,
    );
  });

  test('detects low HP for level', () {
    final AiBuildContext context = AiBuildContext.fromInput(
      makeInput(
        level: 200,
        summaryOverrides: const <String, num>{'HP': 100},
      ),
    );
    final AiBuildAnalysis result = analyzer.analyze(context);

    expect(
      result.recommendations.any((String r) => r.contains('HP')),
      isTrue,
    );
    expect(result.priorityStats, contains('HP'));
  });
}
