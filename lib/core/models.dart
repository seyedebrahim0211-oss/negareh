import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

int _seq = 0;
String newId() => '${DateTime.now().microsecondsSinceEpoch}_${_seq++}';

abstract class Layer {
  final String id;
  Offset pos; // centre, normalized 0..1 in canvas
  double scale;
  double rotation;
  double opacity;
  bool locked;

  Layer({
    String? id,
    this.pos = const Offset(.5, .3),
    this.scale = 1,
    this.rotation = 0,
    this.opacity = 1,
    this.locked = false,
  }) : id = id ?? newId();

  Layer copy({bool newIdentity = false});
}

class TextLayer extends Layer {
  String text;
  String font;
  double size; // font size relative to canvas width
  Color color;
  List<Color?> charColors; // per-character override
  Color? dotColor; // colour of the Persian dots (نقطه‌ها)
  bool bold;
  TextAlign align;
  double lineHeight;
  double letterSpacing; // relative to font size
  Color strokeColor;
  double strokeWidth; // relative to font size
  Color shadowColor;
  double shadowBlur; // relative to font size, 0 = off
  List<Color>? gradient;
  Color? boxColor; // highlight box behind text
  double maxWidth; // relative to canvas width

  TextLayer({
    super.id,
    super.pos,
    super.scale,
    super.rotation,
    super.opacity,
    super.locked,
    required this.text,
    required this.font,
    this.size = .08,
    this.color = Colors.white,
    List<Color?>? charColors,
    this.dotColor,
    this.bold = false,
    this.align = TextAlign.center,
    this.lineHeight = 1.5,
    this.letterSpacing = 0,
    this.strokeColor = Colors.black,
    this.strokeWidth = 0,
    this.shadowColor = const Color(0x99000000),
    this.shadowBlur = 0,
    this.gradient,
    this.boxColor,
    this.maxWidth = .9,
  }) : charColors = charColors ?? List<Color?>.filled(text.length, null, growable: true);

  /// Keeps per-character colours aligned after the text is edited.
  void setText(String t) {
    final old = text;
    var p = 0;
    while (p < old.length && p < t.length && old[p] == t[p]) {
      p++;
    }
    var s = 0;
    while (s < old.length - p && s < t.length - p &&
        old[old.length - 1 - s] == t[t.length - 1 - s]) {
      s++;
    }
    final cc = <Color?>[
      ...charColors.take(p),
      ...List<Color?>.filled(t.length - p - s, null),
      ...charColors.skip(charColors.length - s),
    ];
    text = t;
    charColors = cc.length == t.length ? cc : List<Color?>.filled(t.length, null, growable: true);
  }

  void fixCharColors() {
    if (charColors.length != text.length) {
      charColors = List<Color?>.filled(text.length, null, growable: true);
    }
  }

  bool get hasCharColors => charColors.any((c) => c != null);

  @override
  TextLayer copy({bool newIdentity = false}) => TextLayer(
        id: newIdentity ? null : id,
        pos: pos,
        scale: scale,
        rotation: rotation,
        opacity: opacity,
        locked: locked,
        text: text,
        font: font,
        size: size,
        color: color,
        charColors: List<Color?>.from(charColors, growable: true),
        dotColor: dotColor,
        bold: bold,
        align: align,
        lineHeight: lineHeight,
        letterSpacing: letterSpacing,
        strokeColor: strokeColor,
        strokeWidth: strokeWidth,
        shadowColor: shadowColor,
        shadowBlur: shadowBlur,
        gradient: gradient == null ? null : List<Color>.from(gradient!),
        boxColor: boxColor,
        maxWidth: maxWidth,
      );
}

class IconLayer extends Layer {
  String iconId;
  Color color;
  Color color2;
  double stroke;
  double size; // width relative to canvas width

  IconLayer({
    super.id,
    super.pos,
    super.scale,
    super.rotation,
    super.opacity,
    super.locked,
    required this.iconId,
    this.color = Colors.white,
    this.color2 = const Color(0xFFE8485C),
    this.stroke = 3,
    this.size = .18,
  });

  @override
  IconLayer copy({bool newIdentity = false}) => IconLayer(
        id: newIdentity ? null : id,
        pos: pos,
        scale: scale,
        rotation: rotation,
        opacity: opacity,
        locked: locked,
        iconId: iconId,
        color: color,
        color2: color2,
        stroke: stroke,
        size: size,
      );
}

class Adjustments {
  double exposure = 0, contrast = 0, saturation = 0, warmth = 0, tint = 0;
  double fade = 0, vignette = 0, blur = 0, dim = 0, highlights = 0;
  String? preset;
  double presetStrength = 1;

  Adjustments();

  Adjustments copy() => Adjustments()
    ..exposure = exposure
    ..contrast = contrast
    ..saturation = saturation
    ..warmth = warmth
    ..tint = tint
    ..fade = fade
    ..vignette = vignette
    ..blur = blur
    ..dim = dim
    ..highlights = highlights
    ..preset = preset
    ..presetStrength = presetStrength;

  void reset() {
    exposure = contrast = saturation = warmth = tint = 0;
    fade = vignette = blur = dim = highlights = 0;
    preset = null;
    presetStrength = 1;
  }
}

enum CanvasRatio {
  story('استوری ۹:۱۶', 9 / 16),
  post('پست ۴:۵', 4 / 5),
  square('مربع ۱:۱', 1),
  wide('افقی ۱۶:۹', 16 / 9),
  original('اصلی', 0);

  final String label;
  final double value;
  const CanvasRatio(this.label, this.value);
}

class EditorDoc {
  Uint8List? image; // base photo (already AI-processed if any)
  int imageW = 0, imageH = 0;
  List<Color> bgGradient;
  Uint8List? subjectCutout; // PNG with alpha, same size as image
  bool textBehindSubject = false;
  Alignment imageAlign = Alignment.center;
  double imageZoom = 1;
  CanvasRatio ratio;
  Adjustments adj;
  List<Layer> layers;

  EditorDoc({
    this.image,
    this.imageW = 0,
    this.imageH = 0,
    List<Color>? bgGradient,
    this.subjectCutout,
    this.textBehindSubject = false,
    this.imageAlign = Alignment.center,
    this.imageZoom = 1,
    this.ratio = CanvasRatio.story,
    Adjustments? adj,
    List<Layer>? layers,
  })  : bgGradient = bgGradient ?? const [Color(0xFF0E3B43), Color(0xFF1B6B73)],
        adj = adj ?? Adjustments(),
        layers = layers ?? [];

  double get aspect {
    if (ratio == CanvasRatio.original && imageW > 0 && imageH > 0) {
      return imageW / imageH;
    }
    return ratio.value == 0 ? 9 / 16 : ratio.value;
  }

  EditorDoc copy() => EditorDoc(
        image: image,
        imageW: imageW,
        imageH: imageH,
        bgGradient: List<Color>.from(bgGradient),
        subjectCutout: subjectCutout,
        textBehindSubject: textBehindSubject,
        imageAlign: imageAlign,
        imageZoom: imageZoom,
        ratio: ratio,
        adj: adj.copy(),
        layers: layers.map((l) => l.copy()).toList(),
      );
}

/// 4x5 colour matrices composed into one ColorFilter.
class ColorMatrix {
  static List<double> identity() => [
        1, 0, 0, 0, 0, //
        0, 1, 0, 0, 0,
        0, 0, 1, 0, 0,
        0, 0, 0, 1, 0,
      ];

  /// returns a ∘ b (apply b first, then a)
  static List<double> multiply(List<double> a, List<double> b) {
    final out = List<double>.filled(20, 0);
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 5; c++) {
        var v = c == 4 ? a[r * 5 + 4] : 0.0;
        for (var k = 0; k < 4; k++) {
          v += a[r * 5 + k] * b[k * 5 + c];
        }
        out[r * 5 + c] = v;
      }
    }
    return out;
  }

  static List<double> scale(double r, double g, double b) => [
        r, 0, 0, 0, 0, //
        0, g, 0, 0, 0,
        0, 0, b, 0, 0,
        0, 0, 0, 1, 0,
      ];

  static List<double> offset(double r, double g, double b) => [
        1, 0, 0, 0, r, //
        0, 1, 0, 0, g,
        0, 0, 1, 0, b,
        0, 0, 0, 1, 0,
      ];

  static List<double> contrast(double c) {
    final k = 1 + c;
    final o = 128 * (1 - k);
    return [
      k, 0, 0, 0, o, //
      0, k, 0, 0, o,
      0, 0, k, 0, o,
      0, 0, 0, 1, 0,
    ];
  }

  static List<double> saturation(double s) {
    final x = 1 + s;
    const lr = .2126, lg = .7152, lb = .0722;
    final ir = (1 - x) * lr, ig = (1 - x) * lg, ib = (1 - x) * lb;
    return [
      ir + x, ig, ib, 0, 0, //
      ir, ig + x, ib, 0, 0,
      ir, ig, ib + x, 0, 0,
      0, 0, 0, 1, 0,
    ];
  }

  static List<double> fade(double f) {
    final a = f * .28;
    final k = 1 - a;
    final o = 255 * a * .55;
    return [
      k, 0, 0, 0, o, //
      0, k, 0, 0, o,
      0, 0, k, 0, o,
      0, 0, 0, 1, 0,
    ];
  }

  static List<double> fromValues({
    double exposure = 0,
    double contrast = 0,
    double saturation = 0,
    double warmth = 0,
    double tint = 0,
    double fade = 0,
    double highlights = 0,
  }) {
    var m = identity();
    if (exposure != 0) {
      final e = math.pow(2, exposure).toDouble();
      m = multiply(scale(e, e, e), m);
    }
    if (warmth != 0) {
      m = multiply(scale(1 + warmth * .12, 1 + warmth * .03, 1 - warmth * .14), m);
      m = multiply(offset(warmth * 10, warmth * 2, -warmth * 10), m);
    }
    if (tint != 0) {
      m = multiply(offset(tint * 8, -tint * 12, tint * 8), m);
    }
    if (contrast != 0) m = multiply(ColorMatrix.contrast(contrast), m);
    if (highlights != 0) {
      // compress (or expand) the top end while keeping the blacks
      final k = 1 - highlights * .18;
      m = multiply(scale(k, k, k), m);
    }
    if (saturation != 0) m = multiply(ColorMatrix.saturation(saturation), m);
    if (fade != 0) m = multiply(ColorMatrix.fade(fade), m);
    return m;
  }
}
