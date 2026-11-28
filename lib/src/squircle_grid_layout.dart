import 'dart:convert';

/// An immutable layout that stores the order of stable dashboard item IDs.
class SquircleGridLayout {
  /// Creates a layout from unique, nonempty item IDs in display order.
  SquircleGridLayout(Iterable<String> itemIds)
    : itemIds = List<String>.unmodifiable(itemIds) {
    if (!_validIds(this.itemIds)) {
      throw ArgumentError.value(
        this.itemIds,
        'itemIds',
        'IDs must be nonempty and unique.',
      );
    }
  }

  /// Parses a versioned layout object from JSON.
  ///
  /// Throws [FormatException] for invalid JSON, invalid IDs, or an unsupported
  /// format version.
  factory SquircleGridLayout.fromJson(String source) {
    final data = jsonDecode(source);
    if (data is! Map<String, dynamic> || data['version'] != 1) {
      throw const FormatException('Unsupported grid layout version.');
    }

    final ids = data['itemIds'];
    if (ids is! List || ids.any((id) => id is! String)) {
      throw const FormatException('Grid layout requires a list of string IDs.');
    }
    final itemIds = ids.cast<String>();
    if (!_validIds(itemIds)) {
      throw const FormatException(
        'Grid layout IDs must be nonempty and unique.',
      );
    }
    return SquircleGridLayout(itemIds);
  }

  /// The item IDs in display order.
  final List<String> itemIds;

  /// Encodes the layout as a versioned JSON string.
  String toJson() => jsonEncode({'version': 1, 'itemIds': itemIds});

  /// Applies this layout to current items in their default order.
  ///
  /// Removes missing IDs and appends new IDs in [currentItemIds] order.
  SquircleGridLayout reconcile(Iterable<String> currentItemIds) {
    final remaining = SquircleGridLayout(currentItemIds).itemIds.toSet();
    return SquircleGridLayout([
      ...itemIds.where(remaining.remove),
      ...remaining,
    ]);
  }

  static bool _validIds(List<String> ids) =>
      !ids.contains('') && ids.toSet().length == ids.length;
}
