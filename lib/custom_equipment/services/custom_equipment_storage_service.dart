import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/custom_equipment_item.dart';
import '../models/custom_equipment_stat.dart';

class CustomEquipmentStorageService {
  const CustomEquipmentStorageService();

  static const String _storageKey = 'custom_equipment_items_v1';
  static final RegExp _unsafeUserIdChars = RegExp(r'[^a-zA-Z0-9_-]');

  static String storageKeyForUser(String? userId) {
    final String normalized = (userId ?? '').trim();
    if (normalized.isEmpty) {
      return _storageKey;
    }
    final String safeUid = normalized.replaceAll(_unsafeUserIdChars, '_');
    return '${_storageKey}_$safeUid';
  }

  Future<List<CustomEquipmentItem>> loadItems({String? userId}) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String storageKey = storageKeyForUser(userId);
    final String raw = prefs.getString(storageKey) ?? '[]';
    dynamic decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      await prefs.remove(storageKey);
      return const <CustomEquipmentItem>[];
    }
    if (decoded is! List) {
      await prefs.remove(storageKey);
      return const <CustomEquipmentItem>[];
    }

    final List<CustomEquipmentItem> items = <CustomEquipmentItem>[];
    for (final dynamic row in decoded) {
      if (row is! Map) {
        continue;
      }
      try {
        final CustomEquipmentItem item = CustomEquipmentItem.fromJson(
          Map<String, dynamic>.from(row),
        );
        if (item.isValid) {
          items.add(item);
        }
      } catch (_) {
        continue;
      }
    }

    return items.toList(growable: false);
  }

  Future<void> saveItems(
    List<CustomEquipmentItem> items, {
    String? userId,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String storageKey = storageKeyForUser(userId);
    final String raw = jsonEncode(
      items.map((CustomEquipmentItem item) => item.toJson()).toList(),
    );
    await prefs.setString(storageKey, raw);
  }

  Future<List<CustomEquipmentItem>> upsertItem(
    CustomEquipmentItem item, {
    String? userId,
  }) async {
    final List<CustomEquipmentItem> items = await loadItems(userId: userId);
    CustomEquipmentItem? existing;
    for (final CustomEquipmentItem current in items) {
      if (current.id == item.id) {
        existing = current;
        break;
      }
    }
    final CustomEquipmentItem nextItem;
    if (existing != null && _isSameItemContent(existing, item)) {
      nextItem = item.copyWith(updatedAt: existing.updatedAt);
    } else {
      nextItem = item.copyWith(updatedAt: DateTime.now());
    }
    final List<CustomEquipmentItem> next =
        <CustomEquipmentItem>[
          for (final CustomEquipmentItem existing in items)
            if (existing.id != item.id) existing,
          nextItem,
        ]..sort((CustomEquipmentItem a, CustomEquipmentItem b) {
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
    await saveItems(next, userId: userId);
    return next;
  }

  Future<List<CustomEquipmentItem>> deleteItem(
    String id, {
    String? userId,
  }) async {
    final List<CustomEquipmentItem> items = await loadItems(userId: userId);
    final List<CustomEquipmentItem> next = items
        .where((CustomEquipmentItem item) => item.id != id.trim())
        .toList(growable: false);
    await saveItems(next, userId: userId);
    return next;
  }

  bool _isSameItemContent(CustomEquipmentItem a, CustomEquipmentItem b) {
    final List<CustomEquipmentStat> normalizedStatsA = _normalizedStats(a);
    final List<CustomEquipmentStat> normalizedStatsB = _normalizedStats(b);
    if (a.id != b.id ||
        a.key != b.key ||
        a.name != b.name ||
        a.category != b.category ||
        a.type != b.type ||
        a.imageAssetPath != b.imageAssetPath ||
        a.color != b.color ||
        a.notes != b.notes ||
        a.isFavorite != b.isFavorite ||
        a.source != b.source ||
        a.createdAt.toIso8601String() != b.createdAt.toIso8601String() ||
        normalizedStatsA.length != normalizedStatsB.length) {
      return false;
    }
    for (int index = 0; index < normalizedStatsA.length; index++) {
      final CustomEquipmentStat statA = normalizedStatsA[index];
      final CustomEquipmentStat statB = normalizedStatsB[index];
      if (statA.statKey != statB.statKey ||
          statA.value != statB.value ||
          statA.valueType != statB.valueType) {
        return false;
      }
    }
    return true;
  }

  List<CustomEquipmentStat> _normalizedStats(CustomEquipmentItem item) {
    final List<CustomEquipmentStat> sorted =
        List<CustomEquipmentStat>.from(item.stats)
          ..sort((CustomEquipmentStat a, CustomEquipmentStat b) {
            final String keyA = '${a.statKey}|${a.valueType}|${a.value}';
            final String keyB = '${b.statKey}|${b.valueType}|${b.value}';
            return keyA.compareTo(keyB);
          });
    return sorted;
  }
}
