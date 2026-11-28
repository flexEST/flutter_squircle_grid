import 'package:flutter/material.dart';

/// A themed Material surface clipped to a rounded superellipse by default.
class SquircleCard extends StatelessWidget {
  /// Creates a card with optional styling overrides.
  const SquircleCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.color,
    this.elevation,
    this.side,
    this.clipBehavior = Clip.antiAlias,
  });

  /// The card content.
  final Widget child;

  /// Space between the card edge and its content.
  final EdgeInsetsGeometry padding;

  /// The size of the rounded superellipse corners.
  final BorderRadiusGeometry borderRadius;

  /// The surface color. Defaults to the theme's surface container color.
  final Color? color;

  /// The Material elevation. Defaults to zero.
  final double? elevation;

  /// An optional outline around the card.
  final BorderSide? side;

  /// How the surface and its content are clipped.
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? Theme.of(context).colorScheme.surfaceContainer,
      type: MaterialType.card,
      elevation: elevation ?? 0,
      shape: RoundedSuperellipseBorder(
        borderRadius: borderRadius,
        side: side ?? BorderSide.none,
      ),
      clipBehavior: clipBehavior,
      child: Padding(padding: padding, child: child),
    );
  }
}
