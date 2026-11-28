import 'package:flutter_squircle_grid/flutter_squircle_grid.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('round-trips a versioned layout with stable IDs', () {
    final ids = ['notes', 'review 📝'];
    final layout = SquircleGridLayout(ids);
    ids.clear();

    expect(SquircleGridLayout.fromJson(layout.toJson()).itemIds, [
      'notes',
      'review 📝',
    ]);
    expect(() => layout.itemIds.clear(), throwsUnsupportedError);
  });

  test(
    'reconcile keeps saved positions and appends new IDs in default order',
    () {
      final saved = SquircleGridLayout(['c', 'removed', 'a']);
      expect(saved.reconcile(['a', 'b', 'c', 'd']).itemIds, [
        'c',
        'a',
        'b',
        'd',
      ]);
      expect(saved.reconcile([]).itemIds, isEmpty);
    },
  );

  test('rejects unsupported formats, invalid IDs, and duplicate IDs', () {
    for (final input in [
      '{{',
      '[]',
      '{"version":2,"itemIds":["a"]}',
      '{"version":1,"itemIds":"a"}',
      '{"version":1,"itemIds":[123]}',
      '{"version":1,"itemIds":[""]}',
      '{"version":1,"itemIds":["a","a"]}',
    ]) {
      expect(() => SquircleGridLayout.fromJson(input), throwsFormatException);
    }
    expect(() => SquircleGridLayout(['a', 'a']), throwsArgumentError);
  });
}
