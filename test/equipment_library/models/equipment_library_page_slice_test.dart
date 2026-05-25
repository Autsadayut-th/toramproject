import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/equipment_library/models/equipment_library_item.dart';
import 'package:toramonline/equipment_library/models/equipment_library_page_slice.dart';

void main() {
  group('EquipmentLibraryPageSlice', () {
    test('stores page metadata and items', () {
      const item = EquipmentLibraryItem(
        id: 1,
        key: 'sword_001',
        name: 'Iron Sword',
        color: 'unknown',
        type: '1h_sword',
        stats: <EquipmentStat>[],
        imageAssetPath: '',
        obtainedFrom: <EquipmentObtainedSource>[],
      );
      const slice = EquipmentLibraryPageSlice(
        currentPage: 2,
        totalPages: 10,
        items: [item],
      );
      expect(slice.currentPage, 2);
      expect(slice.totalPages, 10);
      expect(slice.items.length, 1);
      expect(slice.items.first.key, 'sword_001');
    });

    test('stores empty items list', () {
      const slice = EquipmentLibraryPageSlice(
        currentPage: 1,
        totalPages: 0,
        items: <EquipmentLibraryItem>[],
      );
      expect(slice.items, isEmpty);
      expect(slice.totalPages, 0);
    });
  });
}
