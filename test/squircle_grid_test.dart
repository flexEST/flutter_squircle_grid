import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_squircle_grid/flutter_squircle_grid.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('uses responsive columns and mirrors them in RTL', (
    tester,
  ) async {
    await tester.pumpWidget(_host(width: 320, direction: TextDirection.rtl));
    expect(_center(tester, 'a').dx, greaterThan(_center(tester, 'b').dx));
    expect(_center(tester, 'a').dy, _center(tester, 'b').dy);
    expect(_center(tester, 'c').dy, greaterThan(_center(tester, 'a').dy));

    await tester.pumpWidget(_host(width: 150));
    await tester.pumpAndSettle();
    expect(_center(tester, 'a').dx, _center(tester, 'b').dx);
    expect(_center(tester, 'b').dy, greaterThan(_center(tester, 'a').dy));
  });

  testWidgets('animates preview and commits once on drop', (tester) async {
    final changes = <List<String>>[];
    var ids = ['a', 'b', 'c'];
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => _host(
          ids: ids,
          onReorder: (layout) {
            changes.add(layout.itemIds);
            setState(() => ids = layout.itemIds);
          },
        ),
      ),
    );
    final first = _center(tester, 'a');
    final second = _center(tester, 'b');

    final gesture = await tester.startGesture(first);
    await tester.pump(const Duration(milliseconds: 550));
    await gesture.moveTo(second);
    await tester.pumpAndSettle();

    expect(changes, isEmpty);
    expect(_center(tester, 'b'), first);
    await gesture.up();
    await tester.pumpAndSettle();

    expect(changes, [
      ['b', 'a', 'c'],
    ]);
    expect(_center(tester, 'a'), second);
  });

  testWidgets('dropping outside or updating the item IDs cancels the preview', (
    tester,
  ) async {
    final changes = <List<String>>[];
    void capture(SquircleGridLayout layout) => changes.add(layout.itemIds);
    await tester.pumpWidget(_host(onReorder: capture));

    final first = _center(tester, 'a');
    final second = _center(tester, 'b');
    final outside = await tester.startGesture(first);
    await tester.pump(const Duration(milliseconds: 550));
    await outside.moveTo(second);
    await tester.pumpAndSettle();
    await outside.moveTo(const Offset(5, 5));
    await outside.up();
    await tester.pumpAndSettle();
    expect(_center(tester, 'a'), first);

    final stale = await tester.startGesture(first);
    await tester.pump(const Duration(milliseconds: 550));
    await stale.moveTo(second);
    await tester.pumpAndSettle();
    await tester.pumpWidget(_host(ids: ['a', 'b', 'd'], onReorder: capture));
    await stale.up();
    await tester.pumpAndSettle();
    expect(_center(tester, 'a'), first);
    expect(changes, isEmpty);
  });

  testWidgets('scrolls during a drag and accepts the newly visible slot', (
    tester,
  ) async {
    final controller = ScrollController();
    final changes = <List<String>>[];
    await tester.pumpWidget(
      _host(
        width: 150,
        height: 180,
        ids: ['a', 'b', 'c', 'd', 'e'],
        onReorder: (layout) => changes.add(layout.itemIds),
        controller: controller,
      ),
    );

    final grid = tester.getRect(find.byType(SquircleGrid));
    final gesture = await tester.startGesture(_center(tester, 'a'));
    await tester.pump(const Duration(milliseconds: 550));
    await gesture.moveTo(Offset(grid.center.dx, grid.bottom - 4));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(controller.offset, greaterThan(100));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(changes.single.indexOf('a'), greaterThan(1));

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('reorders from the keyboard', (tester) async {
    final changes = <List<String>>[];
    await tester.pumpWidget(
      _host(onReorder: (layout) => changes.add(layout.itemIds)),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);

    expect(changes, [
      ['b', 'a', 'c'],
    ]);
  });

  testWidgets('read-only mode displays a squircle without drag gestures', (
    tester,
  ) async {
    await tester.pumpWidget(_host());
    expect(find.byType(SquircleCard), findsNWidgets(3));
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Material && widget.shape is RoundedSuperellipseBorder,
      ),
      findsNWidgets(3),
    );
    expect(
      find.byWidgetPredicate((widget) => widget is LongPressDraggable),
      findsNothing,
    );
  });
}

Offset _center(WidgetTester tester, String id) => tester.getCenter(
  find.ancestor(of: find.text(id), matching: find.byType(SquircleCard)),
);

Widget _host({
  List<String> ids = const ['a', 'b', 'c'],
  double width = 320,
  double height = 300,
  TextDirection direction = TextDirection.ltr,
  ValueChanged<SquircleGridLayout>? onReorder,
  ScrollController? controller,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: Directionality(
          textDirection: direction,
          child: SizedBox(
            width: width,
            height: height,
            child: SquircleGrid(
              minTileWidth: 130,
              tileHeight: 90,
              controller: controller,
              items: [
                for (final id in ids)
                  SquircleGridItem(
                    id: id,
                    child: Center(child: Text(id)),
                  ),
              ],
              onReorder: onReorder,
            ),
          ),
        ),
      ),
    ),
  );
}
