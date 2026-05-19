import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/custom_equipment_item.dart';

class FirebaseCustomEquipmentService {
  FirebaseCustomEquipmentService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? _safeAuth(),
       _firestore = firestore ?? _safeFirestore();

  static const String _collectionName = 'user_custom_equipment';
  static const String _itemsField = 'items';
  static const String _deletedAtByIdField = 'deletedAtById';

  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;

  static FirebaseAuth? _safeAuth() {
    try {
      if (Firebase.apps.isEmpty) {
        return null;
      }
      return FirebaseAuth.instance;
    } catch (_) {
      return null;
    }
  }

  static FirebaseFirestore? _safeFirestore() {
    try {
      if (Firebase.apps.isEmpty) {
        return null;
      }
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  String? get currentUserId {
    final String uid = _auth?.currentUser?.uid.trim() ?? '';
    if (uid.isEmpty) {
      return null;
    }
    return uid;
  }

  DocumentReference<Map<String, dynamic>>? _userDoc(String uid) {
    final FirebaseFirestore? firestore = _firestore;
    if (firestore == null) {
      return null;
    }
    return firestore.collection(_collectionName).doc(uid);
  }

  Future<List<CustomEquipmentItem>> fetchItems({required String userId}) async {
    final String uid = userId.trim();
    final DocumentReference<Map<String, dynamic>>? userDoc = uid.isEmpty
        ? null
        : _userDoc(uid);
    if (userDoc == null) {
      return const <CustomEquipmentItem>[];
    }

    final DocumentSnapshot<Map<String, dynamic>> snapshot = await userDoc.get();
    final dynamic rawItems = snapshot.data()?[_itemsField];
    final Map<String, DateTime> deletedAtById = _parseDeletedAtById(
      snapshot.data()?[_deletedAtByIdField],
    );
    final List<CustomEquipmentItem> items = _parseItems(rawItems);
    final List<CustomEquipmentItem> filtered =
        items
            .where((CustomEquipmentItem item) {
              return !deletedAtById.containsKey(item.id);
            })
            .toList(growable: false)
          ..sort((CustomEquipmentItem a, CustomEquipmentItem b) {
            return a.name.toLowerCase().compareTo(b.name.toLowerCase());
          });
    return filtered;
  }

  Future<void> saveItems(
    List<CustomEquipmentItem> items, {
    required String userId,
    Set<String> deletedItemIds = const <String>{},
  }) async {
    final String uid = userId.trim();
    final DocumentReference<Map<String, dynamic>>? userDoc = uid.isEmpty
        ? null
        : _userDoc(uid);
    if (userDoc == null) {
      return;
    }

    await _firestore!.runTransaction((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> snapshot = await transaction
          .get(userDoc);
      final dynamic rawItems = snapshot.data()?[_itemsField];
      final dynamic rawDeletedAtById = snapshot.data()?[_deletedAtByIdField];
      final List<CustomEquipmentItem> cloudItems = _parseItems(rawItems);
      final Map<String, DateTime> deletedAtById = _parseDeletedAtById(
        rawDeletedAtById,
      );
      final DateTime now = DateTime.now().toUtc();
      final Set<String> normalizedDeletedIds = deletedItemIds
          .map((String id) => id.trim())
          .where((String id) => id.isNotEmpty)
          .toSet();
      for (final String deletedId in normalizedDeletedIds) {
        deletedAtById[deletedId] = now;
      }
      final List<CustomEquipmentItem> acceptedIncomingItems =
          <CustomEquipmentItem>[];
      for (final CustomEquipmentItem item in items) {
        final DateTime? deletedAt = deletedAtById[item.id];
        if (deletedAt != null && !item.updatedAt.toUtc().isAfter(deletedAt)) {
          continue;
        }
        if (deletedAt != null) {
          deletedAtById.remove(item.id);
        }
        acceptedIncomingItems.add(item);
      }
      final List<CustomEquipmentItem> merged = _mergeByLatestUpdate(
        localItems: cloudItems,
        incomingItems: acceptedIncomingItems,
        deletedIds: deletedAtById.keys.toSet(),
      );
      final List<Map<String, dynamic>> payload = merged
          .map((CustomEquipmentItem item) => item.toJson())
          .toList(growable: false);
      final Map<String, String> deletedPayload = <String, String>{
        for (final MapEntry<String, DateTime> entry in deletedAtById.entries)
          entry.key: entry.value.toIso8601String(),
      };

      transaction.set(userDoc, <String, dynamic>{
        _itemsField: payload,
        _deletedAtByIdField: deletedPayload,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  List<CustomEquipmentItem> _parseItems(dynamic rawItems) {
    if (rawItems is! List) {
      return const <CustomEquipmentItem>[];
    }
    final List<CustomEquipmentItem> items = <CustomEquipmentItem>[];
    for (final dynamic row in rawItems) {
      if (row is! Map) {
        continue;
      }
      final CustomEquipmentItem item = CustomEquipmentItem.fromJson(
        Map<String, dynamic>.from(row),
      );
      if (item.isValid) {
        items.add(item);
      }
    }
    return items;
  }

  List<CustomEquipmentItem> _mergeByLatestUpdate({
    required List<CustomEquipmentItem> localItems,
    required List<CustomEquipmentItem> incomingItems,
    required Set<String> deletedIds,
  }) {
    final Map<String, CustomEquipmentItem> byId = <String, CustomEquipmentItem>{
      for (final CustomEquipmentItem item in localItems)
        if (!deletedIds.contains(item.id)) item.id: item,
    };
    for (final CustomEquipmentItem candidate in incomingItems) {
      if (deletedIds.contains(candidate.id)) {
        continue;
      }
      final CustomEquipmentItem? current = byId[candidate.id];
      if (current == null || candidate.updatedAt.isAfter(current.updatedAt)) {
        byId[candidate.id] = candidate;
      }
    }
    final List<CustomEquipmentItem> merged = byId.values.toList(growable: false)
      ..sort((CustomEquipmentItem a, CustomEquipmentItem b) {
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    return merged;
  }

  Map<String, DateTime> _parseDeletedAtById(dynamic rawDeletedAtById) {
    if (rawDeletedAtById is! Map) {
      return <String, DateTime>{};
    }
    final Map<String, DateTime> deleted = <String, DateTime>{};
    rawDeletedAtById.forEach((dynamic rawKey, dynamic rawValue) {
      final String id = rawKey.toString().trim();
      if (id.isEmpty) {
        return;
      }
      if (rawValue is String) {
        final DateTime? parsed = DateTime.tryParse(rawValue);
        if (parsed != null) {
          deleted[id] = parsed.toUtc();
        }
      }
    });
    return deleted;
  }
}
