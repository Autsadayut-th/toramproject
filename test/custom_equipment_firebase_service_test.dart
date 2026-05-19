import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/custom_equipment/models/custom_equipment_item.dart';
import 'package:toramonline/custom_equipment/models/custom_equipment_stat.dart';
import 'package:toramonline/custom_equipment/services/firebase_custom_equipment_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const String userId = 'user-a';

  CustomEquipmentItem item({
    required String id,
    required String name,
    required DateTime updatedAt,
  }) {
    return CustomEquipmentItem(
      id: id,
      key: 'custom_weapon_$id',
      name: name,
      category: 'weapon',
      type: '1H_SWORD',
      stats: const <CustomEquipmentStat>[
        CustomEquipmentStat(statKey: 'atk', value: 10),
      ],
      createdAt: DateTime.parse('2024-01-01T00:00:00.000Z'),
      updatedAt: updatedAt,
    );
  }

  test('saveItems merges concurrent updates by latest updatedAt', () async {
    final FakeFirebaseFirestore firestore = FakeFirebaseFirestore();
    final FirebaseCustomEquipmentService service =
        FirebaseCustomEquipmentService(firestore: firestore);

    await service.saveItems(<CustomEquipmentItem>[
      item(
        id: 'id-1',
        name: 'Old Name',
        updatedAt: DateTime.parse('2026-01-01T00:00:00.000Z'),
      ),
    ], userId: userId);

    await service.saveItems(<CustomEquipmentItem>[
      item(
        id: 'id-1',
        name: 'New Name',
        updatedAt: DateTime.parse('2026-01-02T00:00:00.000Z'),
      ),
    ], userId: userId);

    final List<CustomEquipmentItem> fetched = await service.fetchItems(
      userId: userId,
    );
    expect(fetched.length, 1);
    expect(fetched.first.name, 'New Name');
  });

  test(
    'delete tombstone prevents item resurrection from stale writes',
    () async {
      final FakeFirebaseFirestore firestore = FakeFirebaseFirestore();
      final FirebaseCustomEquipmentService service =
          FirebaseCustomEquipmentService(firestore: firestore);

      final CustomEquipmentItem stale = item(
        id: 'id-1',
        name: 'Stale Item',
        updatedAt: DateTime.parse('2026-01-01T00:00:00.000Z'),
      );
      await service.saveItems(<CustomEquipmentItem>[stale], userId: userId);

      await service.saveItems(
        const <CustomEquipmentItem>[],
        userId: userId,
        deletedItemIds: <String>{'id-1'},
      );

      await service.saveItems(<CustomEquipmentItem>[stale], userId: userId);

      final List<CustomEquipmentItem> fetched = await service.fetchItems(
        userId: userId,
      );
      expect(fetched, isEmpty);
    },
  );
}
