import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/equipment_library/models/equipment_library_item.dart';
import 'package:toramonline/equipment_library/services/equipment_library_query_service.dart';

void main() {
  EquipmentLibraryItem buildItem({
    required String key,
    required String name,
    required String type,
  }) {
    return EquipmentLibraryItem(
      id: 1,
      key: key,
      name: name,
      color: 'blue',
      type: type,
      stats: const <EquipmentStat>[],
      imageAssetPath: '',
      obtainedFrom: const <EquipmentObtainedSource>[],
    );
  }

  group('EquipmentLibraryQueryService.availableCategories', () {
    test('filters categories case-insensitively', () {
      final Map<String, List<EquipmentLibraryItem>> allCategories =
          <String, List<EquipmentLibraryItem>>{
            'Weapon': <EquipmentLibraryItem>[
              buildItem(key: 'a', name: 'A', type: '1h_sword'),
            ],
            'Armor': <EquipmentLibraryItem>[
              buildItem(key: 'b', name: 'B', type: 'armor'),
            ],
          };

      final List<String> result =
          EquipmentLibraryQueryService.availableCategories(
            repositoryCategories: const <String>['Weapon', 'Armor', 'Special'],
            allCategories: allCategories,
            allowedCategories: <String>{'weapon'},
          );

      expect(result, <String>['Weapon']);
    });
  });

  group('EquipmentLibraryQueryService.filterItems', () {
    test('supports normalized type search tokens', () {
      final List<EquipmentLibraryItem> items = <EquipmentLibraryItem>[
        buildItem(key: 'md_1', name: 'Magic A', type: 'Magic Device'),
        buildItem(key: 'sword_1', name: 'Sword B', type: '1h_sword'),
      ];

      final List<EquipmentLibraryItem> magicDeviceResult =
          EquipmentLibraryQueryService.filterItems(
            items: items,
            query: '@type magic_device',
          );
      final List<EquipmentLibraryItem> oneHandResult =
          EquipmentLibraryQueryService.filterItems(
            items: items,
            query: '@type one handed sword',
          );

      expect(magicDeviceResult.map((EquipmentLibraryItem e) => e.key), <String>[
        'md_1',
      ]);
      expect(oneHandResult.map((EquipmentLibraryItem e) => e.key), <String>[
        'sword_1',
      ]);
    });

    test(
      'supports stat token search without false positive from partial text',
      () {
        final List<EquipmentLibraryItem> items = <EquipmentLibraryItem>[
          EquipmentLibraryItem(
            id: 1,
            key: 'agi_item',
            name: 'AGI Ring',
            color: 'blue',
            type: 'special',
            stats: const <EquipmentStat>[
              EquipmentStat(statKey: 'agi', value: 10, valueType: 'flat'),
            ],
            imageAssetPath: '',
            obtainedFrom: const <EquipmentObtainedSource>[],
          ),
          EquipmentLibraryItem(
            id: 2,
            key: 'magic_item',
            name: 'Magic Ring',
            color: 'blue',
            type: 'special',
            stats: const <EquipmentStat>[
              EquipmentStat(
                statKey: 'magic_pierce',
                value: 10,
                valueType: 'flat',
              ),
            ],
            imageAssetPath: '',
            obtainedFrom: const <EquipmentObtainedSource>[],
          ),
        ];

        final List<EquipmentLibraryItem> result =
            EquipmentLibraryQueryService.filterItems(
              items: items,
              query: '@stat agi',
            );

        expect(result.map((EquipmentLibraryItem e) => e.key), <String>[
          'agi_item',
        ]);
      },
    );

    test('supports element mode and ignores non-positive element stats', () {
      final List<EquipmentLibraryItem> items = <EquipmentLibraryItem>[
        EquipmentLibraryItem(
          id: 1,
          key: 'fire_item',
          name: 'Fire Blade',
          color: 'red',
          type: '1h_sword',
          stats: const <EquipmentStat>[
            EquipmentStat(statKey: 'fire_element', value: 1, valueType: 'flat'),
          ],
          imageAssetPath: '',
          obtainedFrom: const <EquipmentObtainedSource>[],
        ),
        EquipmentLibraryItem(
          id: 2,
          key: 'zero_fire_item',
          name: 'Dormant Fire Blade',
          color: 'red',
          type: '1h_sword',
          stats: const <EquipmentStat>[
            EquipmentStat(statKey: 'fire_element', value: 0, valueType: 'flat'),
          ],
          imageAssetPath: '',
          obtainedFrom: const <EquipmentObtainedSource>[],
        ),
      ];

      final List<EquipmentLibraryItem> result =
          EquipmentLibraryQueryService.filterItems(
            items: items,
            query: '@element fire',
          );

      expect(result.map((EquipmentLibraryItem e) => e.key), <String>[
        'fire_item',
      ]);
    });
  });

  group('EquipmentLibraryQueryService.paginateItems', () {
    test('returns safe current page and expected slice', () {
      final List<EquipmentLibraryItem> items =
          List<EquipmentLibraryItem>.generate(
            10,
            (int index) =>
                buildItem(key: 'k$index', name: 'Item $index', type: 'special'),
          );

      final slice = EquipmentLibraryQueryService.paginateItems(
        filteredItems: items,
        currentPage: 99,
        itemsPerPage: 3,
      );

      expect(slice.currentPage, 4);
      expect(slice.totalPages, 4);
      expect(slice.items.map((EquipmentLibraryItem e) => e.key), <String>[
        'k9',
      ]);
    });
  });
}
