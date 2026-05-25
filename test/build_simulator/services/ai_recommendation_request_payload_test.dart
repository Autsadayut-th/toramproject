import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/build_simulator/services/ai/recommendation_item.dart';
import 'package:toramonline/build_simulator/services/ai_recommendation_request_payload.dart';

void main() {
  group('AiRecommendationRequestPayload.toJson', () {
    test('serializes all fields', () {
      final payload = AiRecommendationRequestPayload(
        level: 200,
        personalStatType: 'STR',
        personalStatValue: 50,
        character: const <String, dynamic>{
          'STR': 255,
          'DEX': 200,
          'INT': 1,
          'AGI': 1,
          'VIT': 1,
        },
        summary: const <String, num>{'ATK': 3000, 'DEF': 500},
        equipmentSlots: const <String, dynamic>{
          'mainWeaponId': 'sword_001',
          'subWeaponId': 'shield_001',
        },
        fallbackRecommendations: const <String>[
          'Increase ATK',
          'Boost CritRate',
        ],
        fallbackRecommendationItems: <AiRecommendationItem>[
          const AiRecommendationItem(
            id: 'rec_1',
            message: 'Equip a crystal for ATK',
            category: 'equipment',
            priority: 1,
            source: 'rule',
            confidence: 0.9,
          ),
        ],
      );

      final json = payload.toJson();
      expect(json['level'], 200);
      expect(json['personalStatType'], 'STR');
      expect(json['personalStatValue'], 50);
      expect(json['character']['STR'], 255);
      expect(json['summary']['ATK'], 3000);
      expect(json['equipmentSlots']['mainWeaponId'], 'sword_001');
      expect(json['fallbackRecommendations'], hasLength(2));
      expect(json['fallbackRecommendationItems'], hasLength(1));
      expect(
        (json['fallbackRecommendationItems'] as List).first['message'],
        'Equip a crystal for ATK',
      );
    });

    test('handles empty lists', () {
      final payload = AiRecommendationRequestPayload(
        level: 1,
        personalStatType: '',
        personalStatValue: 0,
        character: const <String, dynamic>{},
        summary: const <String, num>{},
        equipmentSlots: const <String, dynamic>{},
        fallbackRecommendations: const <String>[],
        fallbackRecommendationItems: const <AiRecommendationItem>[],
      );

      final json = payload.toJson();
      expect(json['fallbackRecommendations'], isEmpty);
      expect(json['fallbackRecommendationItems'], isEmpty);
    });
  });
}
