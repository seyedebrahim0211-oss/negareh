import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/models.dart';
import '../../data/icons.dart';

/// Persian/Arabic letters mapped to their dot-less skeletons. Drawing the full
/// text in the dot colour and the dot-less text on top in the body colour
/// makes only the dots (نقطه‌ها) take the dot colour.
const Map<String, String> _dotless = {
  'ب': 'ٮ', 'پ': 'ٮ', 'ت': 'ٮ', 'ث': 'ٮ', 'ن': 'ں', 'ی': 'ى', 'ي': 'ى', 'ئ': 'ى',
  'ج': 'ح', 'چ': 'ح', 'خ': 'ح', 'ذ': 'د', 'ز': 'ر', 'ژ': 'ر', 'ش': 'س', 'ض': 'ص',
  'ظ': 'ط', 'غ': 'ع', 'ف': 'ڡ', 'ق': 'ٯ', 'ة': 'ه',
};

String dotlessText(String s) {
  final b = StringBuffer();
  for (final ch in s.split('')) {
    b.write(_dotless[ch] ?? ch);
  }
  return b.toString();
}

List<Shadow>? _shadows(TextLayer l, double fs) => l.shadowBlur <= 0
    ? null
    : [
        Shadow(color: l.shadowColor, blurRadius: l.shadowBlur * fs, offset: Offset(0, l.shadowBlur * fs * .25)),
      ];

TextStyle baseTextStyle(TextLayer l, double canvasW) {
  final fs = l.size * canvasW;
  return TextStyle(
    fontFamily: l.font,
    fontSize: fs,
    height: l.lineHeight,
    letterSpacing: l.letterSpacing * fs,
    fontWeight: l.bold ? FontWeight.w700 : FontWeight.w400,
    fontVariations: [FontVariation('wght', l.bold ? 700 : 400)],
  );
}

/// Builds coloured spans; consecutive characters with the same colour share a
/// span so Arabic shaping stays intact.
TextSpan coloredSpan(TextLayer l, String text, TextStyle base, {Color? overrideAll}) {
  l.fixCharColors();
  if (overrideAll != null || !l.hasCharColors) {
    return TextSpan(text: text, style: base.copyWith(color: overrideAll ?? l.color));
  }
  final spans = <TextSpan>[];
  var start = 0;
  Color colorAt(int i) => (i < l.charColors.length ? l.charColors[i] : null) ?? l.color;
  for (var i = 1; i <= text.length; i++) {
    if (i == text.length || colorAt(i) != colorAt(start)) {
      spans.add(TextSpan(text: text.substring(start, i), style: TextStyle(color: colorAt(start))));
      start = i;
    }
  }
  return TextSpan(style: base, children: spans);
}

class TextLayerView extends StatelessWidget {
  final TextLayer layer;
  final double canvasW;
  const TextLayerView(this.layer, this.canvasW, {super.key});

  @override
  Widget build(BuildContext context) {
    final l = layer;
    final base = baseTextStyle(l, canvasW);
    final fs = l.size * canvasW;
    Widget text(String t, {Color? color, Paint? fg, List<Shadow>? shadows}) {
      if (fg != null) {
        return Text(t,
            textAlign: l.align,
            textDirection: TextDirection.rtl,
            style: base.copyWith(foreground: fg, shadows: shadows));
      }
      return Text.rich(
        coloredSpan(l, t, base.copyWith(shadows: shadows), overrideAll: color),
        textAlign: l.align,
        textDirection: TextDirection.rtl,
      );
    }

    final children = <Widget>[];
    final shadows = _shadows(l, fs);

    if (l.strokeWidth > 0) {
      children.add(text(l.text,
          fg: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = l.strokeWidth * fs
            ..strokeJoin = StrokeJoin.round
            ..color = l.strokeColor,
          shadows: shadows));
    }

    Widget fill;
    if (l.dotColor != null) {
      fill = Stack(children: [
        text(l.text, color: l.dotColor, shadows: l.strokeWidth > 0 ? null : shadows),
        text(dotlessText(l.text)),
      ]);
    } else {
      fill = text(l.text, shadows: l.strokeWidth > 0 ? null : shadows);
    }
    if (l.gradient != null && l.gradient!.length >= 2) {
      fill = ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => LinearGradient(
          colors: l.gradient!,
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ).createShader(r),
        child: fill,
      );
    }
    children.add(fill);

    Widget w = Stack(children: children);
    if (l.boxColor != null) {
      w = Container(
        padding: EdgeInsets.symmetric(horizontal: fs * .5, vertical: fs * .2),
        decoration: BoxDecoration(color: l.boxColor, borderRadius: BorderRadius.circular(fs * .35)),
        child: w,
      );
    }
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: canvasW * l.maxWidth),
      child: w,
    );
  }
}

class IconLayerView extends StatelessWidget {
  final IconLayer layer;
  final double canvasW;
  const IconLayerView(this.layer, this.canvasW, {super.key});

  @override
  Widget build(BuildContext context) {
    final def = iconById(layer.iconId);
    final w = layer.size * canvasW;
    if (def == null) return SizedBox(width: w, height: w);
    return SizedBox(
      width: w,
      height: w / def.aspect,
      child: SvgPicture.string(def.svg(layer.color, layer.color2, layer.stroke), fit: BoxFit.contain),
    );
  }
}

Widget layerView(Layer l, double canvasW) {
  if (l is TextLayer) return TextLayerView(l, canvasW);
  if (l is IconLayer) return IconLayerView(l, canvasW);
  return const SizedBox();
}
