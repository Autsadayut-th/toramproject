import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/build_simulator/services/ai/recommendation_item.dart';

void main() {
  group('AiRecommendationItem.fromText', () {
    test('creates item with normalized values', () {
      final AiRecommendationItem item = AiRecommendationItem.fromText(
        message: '  Add Critical Rate crysta  ',
        category: 'stat',
        priority: 2,
        source: 'rule',
        confidence: 0.85,
      );

      expect(item.normalizedMessage, 'Add Critical Rate crysta');
      expect(item.category, 'stat');
      expect(item.priority, 2);
      expect(item.confidence, 0.85);
      expect(item.isValid, isTrue);
    });

    test('empty message creates invalid item', () {
      final AiRecommendationItem item = AiRecommendationItem.fromText(
        message: '   ',
        category: 'stat',
        priority: 2,
        source: 'rule',
        confidence: 0.85,
      );

      expect(item.isValid, isFalse);
    });

    test('generates id from category and message', () {
      final AiRecommendationItem item = AiRecommendationItem.fromText(
        message: 'Refine weapon',
        category: 'equipment',
        priority: 1,
        source: 'rule',
        confidence: 0.9,
      );

      expect(item.id, contains('equipment'));
      expect(item.id, contains('refine_weapon'));
    });

    test('uses provided id when given', () {
      final AiRecommendationItem item = AiRecommendationItem.fromText(
        message: 'Some recommendation',
        category: 'analysis',
        priority: 3,
        source: 'rule',
        confidence: 0.7,
        id: 'custom_id',
      );

      expect(item.id, 'custom_id');
    });
  });

  group('normalizeCategory', () {
    test('returns valid categories unchanged', () {
      for (final String category in AiRecommendationItem.supportedCategories) {
        expect(AiRecommendationItem.normalizeCategory(category), category);
      }
    });

    test('falls back to analysis for unknown categories', () {
      expect(AiRecommendationItem.normalizeCategory('unknown'), 'analysis');
      expect(AiRecommendationItem.normalizeCategory(''), 'analysis');
    });

    test('normalizes with special characters', () {
      expect(AiRecommendationItem.normalizeCategory('  STAT  '), 'stat');
      expect(
        AiRecommendationItem.normalizeCategory('upgrade-path'),
        'upgrade_path',
      );
    });
  });

  group('normalizePriority', () {
    test('clamps priority to valid range', () {
      expect(AiRecommendationItem.normalizePriority(0), 1);
      expect(AiRecommendationItem.normalizePriority(3), 3);
      expect(AiRecommendationItem.normalizePriority(10), 5);
      expect(AiRecommendationItem.normalizePriority(-5), 1);
    });
  });

  group('normalizeConfidence', () {
    test('clamps confidence to 0..1', () {
      expect(AiRecommendationItem.normalizeConfidence(0.5), 0.5);
      expect(AiRecommendationItem.normalizeConfidence(-0.5), 0);
      expect(AiRecommendationItem.normalizeConfidence(1.5), 1);
    });

    test('handles non-finite values', () {
      expect(
        AiRecommendationItem.normalizeConfidence(double.infinity),
        0.5,
      );
      expect(AiRecommendationItem.normalizeConfidence(double.nan), 0.5);
    });
  });

  group('toJson', () {
    test('serializes all fields', () {
      final AiRecommendationItem item = AiRecommendationItem.fromText(
        message: 'Test message',
        category: 'rule',
        priority: 1,
        source: 'rule',
        confidence: 0.9,
        reason: 'Some reason',
        explanation: 'Some explanation',
      );

      final Map<String, dynamic> json = item.toJson();

      expect(json['message'], 'Test message');
      expect(json['category'], 'rule');
      expect(json['priority'], 1);
      expect(json['confidence'], 0.9);
      expect(json['reason'], 'Some reason');
      expect(json['explanation'], 'Some explanation');
    });
  });

  group('copyWith', () {
    test('creates copy with overridden fields', () {
      final AiRecommendationItem original = AiRecommendationItem.fromText(
        message: 'Original',
        category: 'rule',
        priority: 1,
        source: 'rule',
        confidence: 0.9,
      );

      final AiRecommendationItem copy = original.copyWith(
        message: 'Updated',
        priority: 3,
      );

      expect(copy.message, 'Updated');
      expect(copy.priority, 3);
      expect(copy.category, 'rule');
      expect(copy.confidence, 0.9);
    });
  });
}
