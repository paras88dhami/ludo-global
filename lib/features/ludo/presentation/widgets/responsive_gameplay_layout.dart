import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/responsive_layout.dart';

typedef GameplayLayoutBuilder = Widget Function(bool landscape);

/// Keeps the stage in the same element tree across orientation changes.
/// Only constraints and offsets change; match and animation state stay mounted.
class ResponsiveGameplayLayout extends StatelessWidget {
  const ResponsiveGameplayLayout({
    required this.headerBuilder,
    required this.stageBuilder,
    this.powerBarBuilder,
    super.key,
  });

  final GameplayLayoutBuilder headerBuilder;
  final GameplayLayoutBuilder stageBuilder;
  final GameplayLayoutBuilder? powerBarBuilder;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bool landscape = ResponsiveLayout.supportsLandscape(
            width: constraints.maxWidth,
            height: constraints.maxHeight,
          );
          final Widget header = headerBuilder(landscape);
          final Widget? powers = powerBarBuilder?.call(landscape);

          return CustomMultiChildLayout(
            delegate: _GameplayLayoutDelegate(landscape: landscape),
            children: <Widget>[
              LayoutId(
                id: _GameplaySlot.stage,
                child: stageBuilder(landscape),
              ),
              LayoutId(
                id: _GameplaySlot.header,
                child: _railContent(header, landscape),
              ),
              if (powers != null)
                LayoutId(
                  id: _GameplaySlot.powers,
                  child: _railContent(powers, landscape),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _railContent(Widget child, bool landscape) {
    if (!landscape) {
      return child;
    }
    // Large text and short landscape windows may need a scrollable rail.
    return SingleChildScrollView(
      primary: false,
      child: child,
    );
  }
}

enum _GameplaySlot { header, stage, powers }

class _GameplayLayoutDelegate extends MultiChildLayoutDelegate {
  _GameplayLayoutDelegate({required this.landscape});

  final bool landscape;

  @override
  void performLayout(Size size) {
    if (landscape) {
      _layoutLandscape(size);
    } else {
      _layoutPortrait(size);
    }
  }

  void _layoutPortrait(Size size) {
    final BoxConstraints controlConstraints = BoxConstraints(
      maxWidth: size.width,
      maxHeight: size.height,
    );
    final Size header = layoutChild(_GameplaySlot.header, controlConstraints);
    positionChild(_GameplaySlot.header, Offset((size.width - header.width) / 2, 0));

    double bottom = size.height;
    if (hasChild(_GameplaySlot.powers)) {
      final Size powers = layoutChild(
        _GameplaySlot.powers,
        controlConstraints,
      );
      bottom -= powers.height;
      positionChild(
        _GameplaySlot.powers,
        Offset((size.width - powers.width) / 2, bottom),
      );
      bottom -= 8;
    }

    final double top = math.min(size.height, header.height + 4);
    layoutChild(
      _GameplaySlot.stage,
      BoxConstraints.tight(Size(size.width, math.max(0.0, bottom - top))),
    );
    positionChild(_GameplaySlot.stage, Offset(0, top));
  }

  void _layoutLandscape(Size size) {
    final double boardSize = ResponsiveLayout.landscapeBoardSize(
      width: size.width,
      height: size.height,
    );
    final double railWidth = (size.width - boardSize) / 2;
    final double hudInset = ResponsiveLayout.landscapeHudInset(boardSize);
    final double controlWidth = math.min(
      ResponsiveLayout.landscapeRailMaxControlWidth,
      railWidth - 12,
    );
    final double controlHeight = math.max(0.0, size.height - 2 * hudInset);
    final BoxConstraints controlConstraints = BoxConstraints(
      minWidth: controlWidth,
      maxWidth: controlWidth,
      maxHeight: controlHeight,
    );

    layoutChild(_GameplaySlot.stage, BoxConstraints.tight(size));
    positionChild(_GameplaySlot.stage, Offset.zero);

    final Size header = layoutChild(_GameplaySlot.header, controlConstraints);
    positionChild(
      _GameplaySlot.header,
      Offset((railWidth - header.width) / 2, (size.height - header.height) / 2),
    );

    if (hasChild(_GameplaySlot.powers)) {
      final Size powers = layoutChild(_GameplaySlot.powers, controlConstraints);
      positionChild(
        _GameplaySlot.powers,
        Offset(
          size.width - (railWidth + powers.width) / 2,
          (size.height - powers.height) / 2,
        ),
      );
    }
  }

  @override
  bool shouldRelayout(covariant _GameplayLayoutDelegate oldDelegate) {
    return oldDelegate.landscape != landscape;
  }
}
