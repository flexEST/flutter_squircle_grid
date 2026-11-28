# flutter_squircle_grid

A Flutter widget for building responsive dashboards with reorderable squircle
cards. Cards animate into place as you drag, and the grid scrolls when you
drag near the top or bottom. Save an ordered list of stable IDs to restore the
dashboard on the next launch.

Requires Flutter 3.35+ and Dart 3.9+.

## Install

```sh
flutter pub add flutter_squircle_grid
```

## Build a dashboard

```dart
import 'package:flutter/material.dart';
import 'package:flutter_squircle_grid/flutter_squircle_grid.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  static const cards = {
    'revenue': Text('Revenue'),
    'activity': Text('Activity'),
    'notes': Text('Notes'),
  };

  var layout = SquircleGridLayout(cards.keys);

  @override
  Widget build(BuildContext context) {
    return SquircleGrid(
      items: [
        for (final id in layout.itemIds)
          SquircleGridItem(id: id, child: cards[id]!),
      ],
      onReorder: (next) => setState(() => layout = next),
      minTileWidth: 160,
      maxColumns: 4,
      tileHeight: 132,
    );
  }
}
```

Press and hold a card to drag it. Set `dragDelay: Duration.zero` for immediate
dragging. With a card focused, use **Alt+↑** or **Alt+↓** to move it one position.
Screen readers can use the **Move earlier** and **Move later** actions.
Omit `onReorder` for a read-only grid.

The grid needs bounded width. Give it bounded height, such as by putting it in
`Expanded` inside a `Column`, to scroll within that viewport. It builds all
cards and is intended for dashboards with a modest number of items.

## Save and restore the order

```dart
final store = SquircleGridPreferences(key: 'home-dashboard');
final defaults = SquircleGridLayout(['revenue', 'activity', 'notes']);

// Restore once at startup before enabling reordering.
final saved = await store.load();
final initial = saved?.reconcile(defaults.itemIds) ?? defaults;

// Save the new order from onReorder after updating your widget state.
await store.save(SquircleGridLayout(['notes', 'revenue', 'activity']));

// Remove the saved order so the next launch uses the defaults.
await store.clear();
```

Use a distinct key per dashboard. If you save several updates in quick
succession, await each write in order as the example does. Handle
`FormatException` from `load()` to fall back to defaults if stored JSON is
invalid or from an unsupported format. `reconcile` removes IDs for deleted
cards and appends new IDs in the order you supply.

For a file, database, or another storage layer, use the same JSON codec.

```dart
final json = initial.toJson(); // {"version":1,"itemIds":[...]}
final restored = SquircleGridLayout.fromJson(json);
```

## Customize the cards

The grid uses `SquircleCard` by default. Override `cardBuilder` to style each
surface, and `feedbackBuilder` to customize the drag overlay. Use
`spacing`, `padding`, `animationDuration`, and `animationCurve` to adjust
layout and motion. The grid respects the system setting for reduced motion.

```dart
cardBuilder: (context, item) => SquircleCard(
  color: Theme.of(context).colorScheme.primaryContainer,
  borderRadius: BorderRadius.circular(32),
  padding: const EdgeInsets.all(20),
  child: item.child,
),
```

## Run the example

The web example restores the dashboard after a reload and includes a reset
button.

```sh
cd example
flutter pub get
flutter run -d chrome
```

To validate the package locally, run `flutter analyze`, `flutter test`, and
`flutter pub publish --dry-run` from the repository root.
