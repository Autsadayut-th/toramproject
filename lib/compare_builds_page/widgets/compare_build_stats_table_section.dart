part of '../compare_builds_page.dart';

extension _CompareBuildsStatsTableSection on _CompareBuildsPageState {
  Widget _buildCenteredCompareTable({
    required Map<String, dynamic>? firstBuild,
    required Map<String, dynamic>? secondBuild,
    required bool showOnlyDifferences,
    required bool sortByDifference,
  }) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final List<({String key, double left, double right, double delta})> rows =
        _CompareBuildsPageState._compareKeys
            .map((String key) {
              final double leftValue = _summaryValue(firstBuild, key);
              final double rightValue = _summaryValue(secondBuild, key);
              final double delta = rightValue - leftValue;
              return (
                key: key,
                left: leftValue,
                right: rightValue,
                delta: delta,
              );
            })
            .toList(growable: false);

    final List<({String key, double left, double right, double delta})>
    filtered = rows
        .where((({String key, double left, double right, double delta}) row) {
          if (!showOnlyDifferences) {
            return true;
          }
          return row.delta.abs() > 0.000001;
        })
        .toList(growable: false);

    if (sortByDifference) {
      filtered.sort((a, b) {
        final int byDelta = b.delta.abs().compareTo(a.delta.abs());
        if (byDelta != 0) {
          return byDelta;
        }
        return a.key.compareTo(b.key);
      });
    }

    if (filtered.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: colorScheme.onSurface.withValues(alpha: 0.16),
          ),
        ),
        child: Text(
          'No differences found in current filter.',
          style: TextStyle(
            color: colorScheme.onSurface.withValues(alpha: 0.75),
          ),
        ),
      );
    }

    final Widget table = DataTable(
      headingRowColor: WidgetStatePropertyAll(
        colorScheme.surfaceContainerHighest,
      ),
      dataRowMinHeight: 44,
      dataRowMaxHeight: 52,
      columns: const <DataColumn>[
        DataColumn(label: Text('Stat')),
        DataColumn(label: Text('Build A')),
        DataColumn(label: Text('Build B')),
        DataColumn(label: Text('Delta')),
      ],
      rows: filtered
          .map((({String key, double left, double right, double delta}) row) {
            final String deltaText = row.delta > 0
                ? '+${_formatStatValue(row.key, row.delta)}'
                : _formatStatValue(row.key, row.delta);
            final Color deltaColor = row.delta > 0
                ? colorScheme.primary
                : row.delta < 0
                ? colorScheme.error
                : colorScheme.onSurface.withValues(alpha: 0.75);
            final Color rowBorderColor = row.delta == 0
                ? colorScheme.onSurface.withValues(alpha: 0.04)
                : deltaColor.withValues(alpha: 0.30);
            return DataRow(
              color: WidgetStatePropertyAll(
                row.delta == 0
                    ? Colors.transparent
                    : deltaColor.withValues(alpha: 0.06),
              ),
              cells: <DataCell>[
                DataCell(
                  Text(row.key, style: TextStyle(color: colorScheme.onSurface)),
                ),
                DataCell(
                  Text(
                    _formatStatValue(row.key, row.left),
                    style: TextStyle(
                      color: colorScheme.onSurface.withValues(alpha: 0.75),
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    _formatStatValue(row.key, row.right),
                    style: TextStyle(
                      color: colorScheme.onSurface.withValues(alpha: 0.75),
                    ),
                  ),
                ),
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: rowBorderColor),
                    ),
                    child: Text(
                      deltaText,
                      style: TextStyle(
                        color: deltaColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            );
          })
          .toList(growable: false),
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.onSurface.withValues(alpha: 0.16),
            ),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Center(child: table),
            ),
          ),
        );
      },
    );
  }
}
