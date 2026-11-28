import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import 'squircle_card.dart';
import 'squircle_grid_layout.dart';

/// Dashboard content identified by a stable ID that survives app restarts.
class SquircleGridItem {
  /// Creates a dashboard item. IDs must be unique within the grid.
  const SquircleGridItem({required this.id, required this.child})
    : assert(id != '');

  /// The stable ID stored in a [SquircleGridLayout].
  final String id;

  /// The widget displayed inside the card.
  final Widget child;
}

/// Builds the surface around an item's content.
typedef SquircleGridCardBuilder =
    Widget Function(BuildContext context, SquircleGridItem item);

/// Builds the small overlay shown under the pointer during a drag.
typedef SquircleGridFeedbackBuilder =
    Widget Function(BuildContext context, SquircleGridItem item);

/// A responsive, reorderable dashboard with uniformly sized squircle cards.
///
/// Supply [items] in display order. To accept a reorder, rebuild the grid with
/// items ordered according to the layout passed to [onReorder].
///
/// The grid needs bounded width. It builds all items and is intended for
/// dashboards with a modest number of cards. By default it scrolls vertically
/// when placed in a bounded viewport.
class SquircleGrid extends StatefulWidget {
  /// Creates a grid. Set [onReorder] to null for a read-only layout.
  const SquircleGrid({
    super.key,
    required this.items,
    this.onReorder,
    this.minTileWidth = 180,
    this.maxColumns = 6,
    this.tileHeight = 140,
    this.spacing = 12,
    this.padding = const EdgeInsets.all(12),
    this.animationDuration = const Duration(milliseconds: 220),
    this.animationCurve = Curves.easeOutCubic,
    this.dragDelay = kLongPressTimeout,
    this.controller,
    this.physics,
    this.cardBuilder,
    this.feedbackBuilder,
  }) : assert(minTileWidth > 0 && minTileWidth < double.infinity),
       assert(maxColumns > 0),
       assert(tileHeight > 0 && tileHeight < double.infinity),
       assert(spacing >= 0 && spacing < double.infinity);

  /// Items in display order, each with a unique ID.
  final List<SquircleGridItem> items;

  /// Called with the new order after a drop or an accessibility move.
  final ValueChanged<SquircleGridLayout>? onReorder;

  /// Target minimum tile width used to calculate the number of columns.
  ///
  /// Uses a single, narrower column when the viewport is too small.
  final double minTileWidth;

  /// Maximum number of columns, regardless of the available width.
  final int maxColumns;

  /// Height of each tile in logical pixels.
  final double tileHeight;

  /// Horizontal and vertical gap between tiles.
  final double spacing;

  /// Space between the tiles and the edge of the grid.
  final EdgeInsetsGeometry padding;

  /// Duration of a tile's movement animation.
  final Duration animationDuration;

  /// Curve of a tile's movement animation.
  final Curve animationCurve;

  /// How long to press before dragging starts. Use zero for immediate dragging.
  final Duration dragDelay;

  /// Optional controller for the grid's vertical scroll view.
  final ScrollController? controller;

  /// Optional physics for the grid's vertical scroll view.
  final ScrollPhysics? physics;

  /// Builds each card. Defaults to a [SquircleCard] around the item content.
  final SquircleGridCardBuilder? cardBuilder;

  /// Builds drag feedback. Defaults to a small squircle with a drag icon.
  ///
  /// Build a separate widget here if the card contains a [GlobalKey].
  final SquircleGridFeedbackBuilder? feedbackBuilder;

  @override
  State<SquircleGrid> createState() => _SquircleGridState();
}

class _SquircleGridState extends State<SquircleGrid> {
  final Object _dragOwner = Object();
  final GlobalKey _targetKey = GlobalKey();

  List<String>? _dragStartIds;
  String? _draggedId;
  int? _previewIndex;
  Offset? _pointer;
  ScrollableState? _scrollable;
  EdgeDraggingAutoScroller? _autoScroller;
  late _GridGeometry _geometry;

  @override
  void didUpdateWidget(covariant SquircleGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    final startIds = _dragStartIds;
    if (startIds != null &&
        (widget.onReorder == null || !_matchesCurrentOrder(startIds))) {
      _resetDrag();
    }
  }

  @override
  void dispose() {
    _autoScroller?.stopAutoScroll();
    super.dispose();
  }

  bool _matchesCurrentOrder(List<String> ids) {
    if (ids.length != widget.items.length) return false;
    for (var i = 0; i < ids.length; i++) {
      if (ids[i] != widget.items[i].id) return false;
    }
    return true;
  }

  void _beginDrag(String id) {
    if (!mounted || _draggedId != null) return;
    setState(() {
      _draggedId = id;
      _dragStartIds = widget.items.map((item) => item.id).toList();
    });
  }

  void _resetDrag() {
    _autoScroller?.stopAutoScroll();
    _draggedId = null;
    _dragStartIds = null;
    _previewIndex = null;
    _pointer = null;
  }

  void _finishDrag(String id) {
    if (mounted && _draggedId == id) setState(_resetDrag);
  }

  void _moveItem(String id, int to) {
    final ids = widget.items.map((item) => item.id).toList();
    final from = ids.indexOf(id);
    if (from < 0 || from == to || to < 0 || to >= ids.length) return;
    ids.insert(to, ids.removeAt(from));
    widget.onReorder?.call(SquircleGridLayout(ids));
  }

  bool _belongsToGrid(_GridDrag drag) =>
      identical(drag.owner, _dragOwner) && widget.onReorder != null;

  void _movePointer(Offset pointer) {
    if (_draggedId == null) return;
    _pointer = pointer;
    _updatePreview();

    final context = _targetKey.currentContext;
    if (context == null) return;
    final scrollable = Scrollable.of(context);
    final viewport = scrollable.context.findRenderObject();
    if (viewport is! RenderBox || !viewport.hasSize) return;
    final localPointer = viewport.globalToLocal(pointer);
    if (!(Offset.zero & viewport.size).inflate(1).contains(localPointer)) {
      _autoScroller?.stopAutoScroll();
      return;
    }

    if (_scrollable != scrollable) {
      _autoScroller?.stopAutoScroll();
      _scrollable = scrollable;
      _autoScroller = EdgeDraggingAutoScroller(
        scrollable,
        velocityScalar: 12,
        onScrollViewScrolled: () {
          final pointer = _pointer;
          if (mounted && pointer != null) _movePointer(pointer);
        },
      );
    }

    _autoScroller?.startAutoScrollIfNecessary(
      Rect.fromCenter(
        center: pointer,
        width: math.min(1.0, viewport.size.width),
        height: math.min(72.0, viewport.size.height),
      ),
    );
  }

  int? _indexAt(Offset pointer) {
    final box = _targetKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || widget.items.isEmpty) return null;
    final local = box.globalToLocal(pointer);
    if (!(Offset.zero & box.size).contains(local)) return null;
    return _geometry.indexAt(local, widget.items.length);
  }

  void _updatePreview() {
    final pointer = _pointer;
    if (pointer == null || _draggedId == null) return;
    final next = _indexAt(pointer);
    if (_previewIndex != next) setState(() => _previewIndex = next);
  }

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    final padding = widget.padding.resolve(direction);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth) {
          throw FlutterError('SquircleGrid requires a bounded width.');
        }
        assert(padding.isNonNegative);
        final geometry = _geometry = _GridGeometry(
          width: constraints.maxWidth,
          padding: padding,
          direction: direction,
          tileHeight: widget.tileHeight,
          minTileWidth: widget.minTileWidth,
          maxColumns: widget.maxColumns,
          spacing: widget.spacing,
        );
        final items = [...widget.items];
        final ids = SquircleGridLayout(items.map((item) => item.id)).itemIds;
        final from = ids.indexOf(_draggedId ?? '');
        final to = _previewIndex;
        if (from >= 0 && to != null && to < items.length) {
          items.insert(to, items.removeAt(from));
        }
        final defaultIndexes = {
          for (var index = 0; index < ids.length; index++) ids[index]: index,
        };

        return SingleChildScrollView(
          controller: widget.controller,
          physics: widget.physics,
          child: DragTarget<_GridDrag>(
            key: _targetKey,
            onWillAcceptWithDetails: (details) =>
                _belongsToGrid(details.data) &&
                (_draggedId == null || _draggedId == details.data.id),
            onAcceptWithDetails: (details) {
              final id = details.data.id;
              if (_draggedId != id || !_belongsToGrid(details.data)) return;
              final index = _indexAt(details.offset);
              _finishDrag(id);
              if (index != null) _moveItem(id, index);
            },
            builder: (context, _, _) => SizedBox(
              width: constraints.maxWidth,
              height: geometry.heightFor(items.length),
              child: Stack(
                children: [
                  for (var index = 0; index < items.length; index++)
                    AnimatedPositioned(
                      key: ValueKey(items[index].id),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : widget.animationDuration,
                      curve: widget.animationCurve,
                      left: geometry.leftFor(index),
                      top: geometry.topFor(index),
                      width: geometry.tileWidth,
                      height: widget.tileHeight,
                      child: _buildTile(
                        context,
                        items[index],
                        defaultIndexes[items[index].id]!,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTile(BuildContext context, SquircleGridItem item, int index) {
    final card =
        widget.cardBuilder?.call(context, item) ??
        SquircleCard(child: item.child);
    if (widget.onReorder == null) return card;

    final actions = <CustomSemanticsAction, VoidCallback>{
      if (index > 0)
        const CustomSemanticsAction(label: 'Move earlier'): () =>
            _moveItem(item.id, index - 1),
      if (index < widget.items.length - 1)
        const CustomSemanticsAction(label: 'Move later'): () =>
            _moveItem(item.id, index + 1),
    };

    final feedback = FractionalTranslation(
      translation: const Offset(-0.5, -0.5),
      child:
          widget.feedbackBuilder?.call(context, item) ??
          SquircleCard(
            padding: EdgeInsets.zero,
            elevation: 6,
            color: Theme.of(context).colorScheme.primaryContainer,
            child: const SizedBox.square(
              dimension: 48,
              child: Icon(Icons.drag_indicator),
            ),
          ),
    );

    final draggable = LongPressDraggable<_GridDrag>(
      data: _GridDrag(_dragOwner, item.id),
      maxSimultaneousDrags: _draggedId == null || _draggedId == item.id ? 1 : 0,
      delay: widget.dragDelay,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      onDragStarted: () => _beginDrag(item.id),
      onDragUpdate: (details) {
        if (_draggedId == item.id) {
          _movePointer(details.globalPosition);
        }
      },
      onDragEnd: (_) => _finishDrag(item.id),
      feedback: feedback,
      child: Opacity(opacity: _draggedId == item.id ? 0.4 : 1, child: card),
    );

    return Semantics(
      container: true,
      customSemanticsActions: actions,
      child: CallbackShortcuts(
        bindings: {
          if (index > 0)
            const SingleActivator(LogicalKeyboardKey.arrowUp, alt: true): () =>
                _moveItem(item.id, index - 1),
          if (index < widget.items.length - 1)
            const SingleActivator(
              LogicalKeyboardKey.arrowDown,
              alt: true,
            ): () =>
                _moveItem(item.id, index + 1),
        },
        child: Focus(child: draggable),
      ),
    );
  }
}

class _GridDrag {
  const _GridDrag(this.owner, this.id);

  final Object owner;
  final String id;
}

class _GridGeometry {
  _GridGeometry({
    required double width,
    required this.padding,
    required this.direction,
    required this.tileHeight,
    required double minTileWidth,
    required int maxColumns,
    required this.spacing,
  }) {
    final availableWidth = math.max(0.0, width - padding.horizontal);
    columns = ((availableWidth + spacing) / (minTileWidth + spacing))
        .clamp(1, maxColumns)
        .floor();
    tileWidth = (availableWidth - (columns - 1) * spacing) / columns;
  }

  final EdgeInsets padding;
  final TextDirection direction;
  final double tileHeight;
  final double spacing;
  late final int columns;
  late final double tileWidth;

  double get _horizontalStride => tileWidth + spacing;
  double get _verticalStride => tileHeight + spacing;

  double leftFor(int index) {
    final column = index % columns;
    final visualColumn = direction == TextDirection.ltr
        ? column
        : columns - 1 - column;
    return padding.left + visualColumn * _horizontalStride;
  }

  double topFor(int index) =>
      padding.top + (index ~/ columns) * _verticalStride;

  double heightFor(int count) {
    if (count == 0) return padding.vertical;
    return topFor(count - 1) + tileHeight + padding.bottom;
  }

  int indexAt(Offset point, int count) {
    final visualColumn = _horizontalStride == 0
        ? 0
        : ((point.dx - padding.left + spacing / 2) / _horizontalStride)
              .floor()
              .clamp(0, columns - 1);
    final column = direction == TextDirection.ltr
        ? visualColumn
        : columns - 1 - visualColumn;
    final row = ((point.dy - padding.top + spacing / 2) / _verticalStride)
        .floor()
        .clamp(0, (count - 1) ~/ columns);
    return math.min(row * columns + column, count - 1);
  }
}
