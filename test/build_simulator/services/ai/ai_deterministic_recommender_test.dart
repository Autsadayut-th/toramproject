import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/build_simulator/services/ai/ai_deterministic_recommender.dart';
import 'package:toramonline/build_simulator/services/ai/ai_models.dart';
import 'package:toramonline/build_simulator/services/ai/recommendation_item.dart';
import 'package:toramonline/equipment_library/models/equipment_library_item.dart';

void main() {
  const AiDeterministicRecommender recommender = AiDeterministicRecommender();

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
      crystalKeysByEquipment: crystalKeysByEquipment,
      crystalUpgradeFromByKey: const <String, String?>{},
      normalizedMainWeaponType: '1H_SWORD',
      ruleSet: null,
    );
  }

  test('suggests filling missing equipment slots', () {
    final AiBuildContext context = AiBuildContext.fromInput(
      makeInput(
        mainWeaponId: null,
        armorId: null,
      ),
    );
    final List<AiRecommendationItem> items = recommender.suggest(context);

    expect(
      items.any(
        (AiRecommendationItem item) =>
            item.category == 'equipment' &&
            item.normalizedMessage.contains('incomplete'),
      ),
      isTrue,
    );
  });

  test('suggests refine targets at high levels', () {
    final AiBuildContext context = AiBuildContext.fromInput(
      makeInput(
        level: 150,
        enhanceMain: 2,
        enhanceArmor: 1,
      ),
    );
    final List<AiRecommendationItem> items = recommender.suggest(context);

    expect(
      items.any(
        (AiRecommendationItem item) => item.category == 'upgrade_path',
      ),
      isTrue,
    );
  });

  test('suggests crysta for empty slots', () {
    final AiBuildContext context = AiBuildContext.fromInput(
      makeInput(
        crystalKeysByEquipment: const <String, List<String>>{
          'Main Weapon': <String>[],
        },
      ),
    );
    final List<AiRecommendationItem> items = recommender.suggest(context);

    expect(
      items.any(
        (AiRecommendationItem item) =>
            item.category == 'crysta' &&
            item.normalizedMessage.contains('no crysta'),
      ),
      isTrue,
    );
  });

  test('all items have valid category', () {
    final AiBuildContext context = AiBuildContext.fromInput(
      makeInput(
        mainWeaponId: null,
        enhanceMain: 0,
        crystalKeysByEquipment: const <String, List<String>>{
          'Armor': <String>[],
        },
      ),
    );
    final List<AiRecommendationItem> items = recommender.suggest(context);

    for (final AiRecommendationItem item in items) {
      expect(
        AiRecommendationItem.supportedCategories.contains(item.category),
        isTrue,
        reason: 'Category "${item.category}" is not supported',
      );
    }
  });
}
