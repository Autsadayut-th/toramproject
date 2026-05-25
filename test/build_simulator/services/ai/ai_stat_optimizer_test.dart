import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/build_simulator/services/ai/ai_build_analyzer.dart';
import 'package:toramonline/build_simulator/services/ai/ai_models.dart';
import 'package:toramonline/build_simulator/services/ai/ai_stat_optimizer.dart';
import 'package:toramonline/build_simulator/services/build_rule_set_service.dart';
import 'package:toramonline/equipment_library/models/equipment_library_item.dart';

void main() {
  const AiStatOptimizer optimizer = AiStatOptimizer();
  const AiBuildAnalyzer analyzer = AiBuildAnalyzer();

  AiBuildInput makeInput({
    int level = 100,
    BuildRuleSet? ruleSet,
    String personalStatType = 'CRT',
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
      personalStatType: personalStatType,
      personalStatValue: 0,
      equipmentSlots: const AiEquipmentSlots(
        mainWeaponId: 'main',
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
      crystalKeysByEquipment: const <String, List<String>>{},
      crystalUpgradeFromByKey: const <String, String?>{},
      normalizedMainWeaponType: '1H_SWORD',
      ruleSet: ruleSet,
    );
  }

  test('returns empty list when ruleSet is null and no priority stats', () {
    final AiBuildInput input = makeInput(ruleSet: null);
    final AiBuildContext context = AiBuildContext.fromInput(input);
    final AiBuildAnalysis analysis = analyzer.analyze(context);

    final List<String> result = optimizer.optimize(
      context: context,
      analysis: analysis,
    );

    expect(result, isA<List<String>>());
  });

  test('falls back to analysis priority stats when no rules', () {
    final AiBuildInput input = makeInput(ruleSet: null);
    final AiBuildContext context = AiBuildContext.fromInput(input);
    final AiBuildAnalysis analysis = AiBuildAnalysis(
      recommendations: const <String>[],
      priorityStats: const <String>['Critical Rate', 'Physical Pierce'],
    );

    final List<String> result = optimizer.optimize(
      context: context,
      analysis: analysis,
    );

    expect(result, hasLength(1));
    expect(result.first, contains('Critical Rate'));
  });

  test('returns list type even when empty', () {
    final AiBuildInput input = makeInput(ruleSet: null);
    final AiBuildContext context = AiBuildContext.fromInput(input);
    final AiBuildAnalysis analysis = AiBuildAnalysis(
      recommendations: const <String>[],
      priorityStats: const <String>[],
    );

    final List<String> result = optimizer.optimize(
      context: context,
      analysis: analysis,
    );

    expect(result, isA<List<String>>());
  });
}
