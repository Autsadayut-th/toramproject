import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/shared/toram_radar_profile.dart';

void main() {
  group('ToramRadarProfile.metrics', () {
    test('has 8 metrics', () {
      expect(ToramRadarProfile.metrics.length, 8);
    });

    test('metric ids are unique', () {
      final ids = ToramRadarProfile.metrics.map((m) => m.id).toSet();
      expect(ids.length, ToramRadarProfile.metrics.length);
    });

    test('all caps are positive', () {
      for (final metric in ToramRadarProfile.metrics) {
        expect(metric.cap, greaterThan(0), reason: '${metric.id} cap > 0');
      }
    });
  });

  group('ToramRadarProfile.metricValue', () {
    test('returns ATK for physical_atk metric', () {
      final summary = <String, num>{'ATK': 3000, 'MATK': 500};
      expect(ToramRadarProfile.metricValue(summary, 'physical_atk'), 3000);
    });

    test('returns MATK for magic_atk metric', () {
      final summary = <String, num>{'ATK': 100, 'MATK': 2500};
      expect(ToramRadarProfile.metricValue(summary, 'magic_atk'), 2500);
    });

    test('returns DEF for def metric', () {
      final summary = <String, num>{'DEF': 800};
      expect(ToramRadarProfile.metricValue(summary, 'def'), 800);
    });

    test('returns MDEF for mdef metric', () {
      final summary = <String, num>{'MDEF': 600};
      expect(ToramRadarProfile.metricValue(summary, 'mdef'), 600);
    });

    test('returns Accuracy for hit metric', () {
      final summary = <String, num>{'Accuracy': 300};
      expect(ToramRadarProfile.metricValue(summary, 'hit'), 300);
    });

    test('returns FLEE for flee metric', () {
      final summary = <String, num>{'FLEE': 200};
      expect(ToramRadarProfile.metricValue(summary, 'flee'), 200);
    });

    test('returns ASPD for aspd metric', () {
      final summary = <String, num>{'ASPD': 5000};
      expect(ToramRadarProfile.metricValue(summary, 'aspd'), 5000);
    });

    test('returns CSPD for cspd metric', () {
      final summary = <String, num>{'CSPD': 1500};
      expect(ToramRadarProfile.metricValue(summary, 'cspd'), 1500);
    });

    test('returns 0 for unknown metric', () {
      expect(ToramRadarProfile.metricValue({}, 'unknown'), 0);
    });

    test('returns 0 for missing summary key', () {
      expect(ToramRadarProfile.metricValue({}, 'physical_atk'), 0);
    });
  });

  group('ToramRadarProfile.normalizeRatio', () {
    test('linear returns same ratio', () {
      expect(
        ToramRadarProfile.normalizeRatio(
          ratio: 0.5,
          curve: ToramRadarScaleCurve.linear,
        ),
        0.5,
      );
    });

    test('linear clamps to 0-1', () {
      expect(
        ToramRadarProfile.normalizeRatio(
          ratio: -0.5,
          curve: ToramRadarScaleCurve.linear,
        ),
        0.0,
      );
      expect(
        ToramRadarProfile.normalizeRatio(
          ratio: 1.5,
          curve: ToramRadarScaleCurve.linear,
        ),
        1.0,
      );
    });

    test('sqrt returns square root of ratio', () {
      final result = ToramRadarProfile.normalizeRatio(
        ratio: 0.25,
        curve: ToramRadarScaleCurve.sqrt,
      );
      expect(result, closeTo(0.5, 0.001));
    });

    test('log returns logarithmic scaling', () {
      final result = ToramRadarProfile.normalizeRatio(
        ratio: 1.0,
        curve: ToramRadarScaleCurve.log,
      );
      expect(result, closeTo(1.0, 0.001));
    });

    test('log returns 0 for ratio 0', () {
      final result = ToramRadarProfile.normalizeRatio(
        ratio: 0.0,
        curve: ToramRadarScaleCurve.log,
      );
      expect(result, closeTo(0.0, 0.001));
    });
  });

  group('ToramRadarProfile.normalizedFromRaw', () {
    test('returns 0 for negative raw', () {
      const metric = ToramRadarMetricSpec(id: 'test', label: 'Test', cap: 1000);
      final result = ToramRadarProfile.normalizedFromRaw(
        raw: -100,
        metric: metric,
      );
      expect(result, 0.0);
    });

    test('returns 0 when cap is 0', () {
      const metric = ToramRadarMetricSpec(id: 'test', label: 'Test', cap: 0);
      final result = ToramRadarProfile.normalizedFromRaw(
        raw: 100,
        metric: metric,
      );
      expect(result, 0.0);
    });

    test('clamps raw to cap', () {
      const metric = ToramRadarMetricSpec(id: 'test', label: 'Test', cap: 1000);
      final result = ToramRadarProfile.normalizedFromRaw(
        raw: 2000,
        metric: metric,
      );
      expect(result, closeTo(1.0, 0.001));
    });

    test('normalizes with sqrt curve', () {
      const metric = ToramRadarMetricSpec(
        id: 'test',
        label: 'Test',
        cap: 100,
        curve: ToramRadarScaleCurve.sqrt,
      );
      final result = ToramRadarProfile.normalizedFromRaw(
        raw: 25,
        metric: metric,
      );
      expect(result, closeTo(math.sqrt(0.25), 0.001));
    });
  });

  group('ToramRadarProfile.buildLabelAnchors', () {
    test('returns empty list for 0 axes', () {
      final anchors = ToramRadarProfile.buildLabelAnchors(axisCount: 0);
      expect(anchors, isEmpty);
    });

    test('returns correct number of anchors', () {
      final anchors = ToramRadarProfile.buildLabelAnchors(axisCount: 8);
      expect(anchors.length, 8);
    });

    test('anchor indices are sequential', () {
      final anchors = ToramRadarProfile.buildLabelAnchors(axisCount: 4);
      final indices = anchors.map((a) => a.index).toList()..sort();
      expect(indices, [0, 1, 2, 3]);
    });
  });
}
