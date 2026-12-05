import 'dart:ui' as ui;
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../data/presets.dart';
import '../render/layer_views.dart';
import 'editor_controller.dart';

class EditorCanvas extends StatefulWidget {
  final EditorController c;
  final GlobalKey repaintKey;
  final bool exporting;
  final ValueChanged<Layer> onLayerActions;
  final void Function(TextLayer) onEditText;
  const EditorCanvas({
    super.key,
    required this.c,
    required this.repaintKey,
    required this.onEditText,
    required this.onLayerActions,
    this.exporting = false,
  });

  @override
  State<EditorCanvas> createState() => _EditorCanvasState();
}

class _EditorCanvasState extends State<EditorCanvas> {
  Offset _startPos = Offset.zero;
  Offset _startFocal = Offset.zero;
  double _startScale = 1, _startRot = 0;
  Layer? _pinchLayer;
  bool _guideV = false, _guideH = false;

  EditorController get c => widget.c;

  Widget _photo(EditorDoc d, {bool cutout = false}) {
    final bytes = cutout ? d.subjectCutout! : d.image!;
    Widget w = Image.memory(
      bytes,
      fit: BoxFit.cover,
      alignment: d.imageAlign,
      gaplessPlayback: true,
      width: double.infinity,
      height: double.infinity,
      filterQuality: FilterQuality.high,
    );
    w = Transform.scale(scale: d.imageZoom, alignment: d.imageAlign, child: w);
    w = ColorFiltered(colorFilter: adjustmentFilter(d.adj), child: w);
    if (!cutout && d.adj.blur > 0) {
      w = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: d.adj.blur * 12, sigmaY: d.adj.blur * 12, tileMode: TileMode.clamp),
        child: w,
      );
    }
    return RepaintBoundary(child: ClipRect(child: w));
  }

  @override
  Widget build(BuildContext context) {
    final d = c.doc;
    return AspectRatio(
      aspectRatio: d.aspect,
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        final vig = totalVignette(d.adj);
        final layers = d.layers.map((l) => _layer(l, w, h)).toList();

        final stack = Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () => c.select(null),
                onScaleStart: (_) => _pinchLayer = null,
                onScaleUpdate: (gesture) {
                  final layer = c.selected;
                  if (gesture.pointerCount < 2 || layer == null || layer.locked) return;
                  if (_pinchLayer == null) {
                    c.snapshot();
                    _pinchLayer = layer;
                    _startScale = layer.scale;
                    _startRot = layer.rotation;
                  }
                  setState(() {
                    layer.scale = (_startScale * gesture.scale).clamp(.15, 8);
                    final angle = _startRot + gesture.rotation;
                    final snap = (angle / (math.pi / 4)).round() * math.pi / 4;
                    layer.rotation = (angle - snap).abs() < .05 ? snap : angle;
                  });
                },
                onScaleEnd: (_) {
                  if (_pinchLayer != null) c.update();
                  _pinchLayer = null;
                },
                child: d.image != null
                    ? _photo(d)
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: d.bgGradient,
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                        ),
                      ),
              ),
            ),
            if (d.adj.dim > 0)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: d.adj.dim * .6)),
                  ),
                ),
              ),
            if (vig > 0)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        radius: .95,
                        colors: [Colors.transparent, Colors.black.withValues(alpha: vig * .75)],
                        stops: const [.55, 1],
                      ),
                    ),
                  ),
                ),
              ),
            ...layers,
            if (d.textBehindSubject && d.subjectCutout != null && d.image != null)
              Positioned.fill(child: IgnorePointer(child: _photo(d, cutout: true))),
            if (!widget.exporting && _guideV)
              Positioned(left: w / 2 - .5, top: 0, bottom: 0, child: Container(width: 1, color: Colors.pinkAccent)),
            if (!widget.exporting && _guideH)
              Positioned(top: h / 2 - .5, left: 0, right: 0, child: Container(height: 1, color: Colors.pinkAccent)),
          ],
        );
        return RepaintBoundary(key: widget.repaintKey, child: stack);
      }),
    );
  }

  Widget _layer(Layer l, double w, double h) {
    final selected = !widget.exporting && c.selectedId == l.id;
    Widget child = layerView(l, w);
    child = Opacity(opacity: l.opacity.clamp(0, 1), child: child);
    child = Container(
      padding: const EdgeInsets.all(6),
      decoration: selected
          ? BoxDecoration(
              border: Border.all(color: Colors.white.withValues(alpha: .9), width: 1),
              borderRadius: BorderRadius.circular(6),
              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
            )
          : null,
      child: child,
    );
    child = Transform.rotate(angle: l.rotation, child: Transform.scale(scale: l.scale, child: child));

    return Positioned(
      left: l.pos.dx * w,
      top: l.pos.dy * h,
      child: FractionalTranslation(
        translation: const Offset(-.5, -.5),
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => c.select(l.id),
          key: ValueKey(l.id),
          onLongPress: widget.exporting ? null : () => widget.onLayerActions(l),
          onDoubleTap: () {
            c.select(l.id);
            if (l is TextLayer) widget.onEditText(l);
          },
          onScaleStart: l.locked
              ? null
              : (s) {
                  c.snapshot();
                  c.selectedId = l.id;
                  _startPos = l.pos;
                  _startFocal = s.focalPoint;
                  _startScale = l.scale;
                  _startRot = l.rotation;
                },
          onScaleUpdate: l.locked
              ? null
              : (s) {
                  var p = _startPos + Offset((s.focalPoint.dx - _startFocal.dx) / w, (s.focalPoint.dy - _startFocal.dy) / h);
                  _guideV = (p.dx - .5).abs() < .012;
                  _guideH = (p.dy - .5).abs() < .012;
                  if (_guideV) p = Offset(.5, p.dy);
                  if (_guideH) p = Offset(p.dx, .5);
                  l.pos = Offset(p.dx.clamp(-.2, 1.2), p.dy.clamp(-.2, 1.2));
                  if (s.pointerCount > 1) {
                    l.scale = (_startScale * s.scale).clamp(.15, 8);
                    var r = _startRot + s.rotation;
                    // snap to straight angles
                    for (final a in [0.0, .785398, -.785398, 2.356194, -2.356194, 1.5708, -1.5708, 3.14159, -3.14159]) {
                      if ((r - a).abs() < .05) r = a;
                    }
                    l.rotation = r;
                  }
                  setState(() {});
                },
          onScaleEnd: (_) {
            _guideV = _guideH = false;
            c.update();
          },
          child: child,
        ),
      ),
    );
  }
}
