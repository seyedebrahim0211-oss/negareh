import 'package:flutter/material.dart';

import '../core/models.dart';

class ColorPreset {
  final String id;
  final String name;
  final double exposure, contrast, saturation, warmth, tint, fade, highlights;
  final double vignette;
  const ColorPreset(
    this.id,
    this.name, {
    this.exposure = 0,
    this.contrast = 0,
    this.saturation = 0,
    this.warmth = 0,
    this.tint = 0,
    this.fade = 0,
    this.highlights = 0,
    this.vignette = 0,
  });
}

/// Looks inspired by the three reference photos plus popular story styles.
const presets = <ColorPreset>[
  ColorPreset('gold', 'طلایی حرم', exposure: .06, contrast: .12, saturation: .25, warmth: .55, vignette: .2),
  ColorPreset('desert', 'مات کویری', contrast: -.18, saturation: -.35, warmth: .25, fade: .55, highlights: .3),
  ColorPreset('sunset', 'غروب پاستلی', exposure: .1, contrast: -.08, saturation: -.08, warmth: .4, tint: .18, fade: .35),
  ColorPreset('turquoise', 'فیروزه‌ای', contrast: .1, saturation: .22, warmth: -.35, tint: -.05),
  ColorPreset('cinema', 'سینمایی', contrast: .25, saturation: -.15, warmth: -.12, fade: .15, vignette: .35),
  ColorPreset('nostalgia', 'نوستالژی', contrast: -.05, saturation: -.25, warmth: .45, fade: .6),
  ColorPreset('clear', 'شفاف', exposure: .1, contrast: .12, saturation: .15),
  ColorPreset('spring', 'بهاری', exposure: .05, saturation: .3, tint: -.15, warmth: .1),
  ColorPreset('night', 'شب آبی', exposure: -.2, saturation: -.2, warmth: -.45, vignette: .4),
  ColorPreset('rose', 'گلبهی', exposure: .08, saturation: -.05, warmth: .2, tint: .3, fade: .25),
  ColorPreset('matte', 'مات نرم', contrast: -.2, fade: .5, highlights: .25),
  ColorPreset('bw', 'سیاه و سفید', contrast: .2, saturation: -1),
  ColorPreset('sepia', 'قهوه‌ای کهنه', saturation: -.7, warmth: .8, fade: .3),
  ColorPreset('vivid', 'زنده', contrast: .18, saturation: .45),
];

ColorPreset? presetById(String? id) {
  for (final p in presets) {
    if (p.id == id) return p;
  }
  return null;
}

/// Total colour matrix: user sliders + preset (scaled by strength).
List<double> adjustmentMatrix(Adjustments a) {
  final p = presetById(a.preset);
  final s = p == null ? 0.0 : a.presetStrength;
  return ColorMatrix.fromValues(
    exposure: a.exposure + (p?.exposure ?? 0) * s,
    contrast: a.contrast + (p?.contrast ?? 0) * s,
    saturation: (a.saturation + (p?.saturation ?? 0) * s).clamp(-1.0, 2.0),
    warmth: a.warmth + (p?.warmth ?? 0) * s,
    tint: a.tint + (p?.tint ?? 0) * s,
    fade: a.fade + (p?.fade ?? 0) * s,
    highlights: a.highlights + (p?.highlights ?? 0) * s,
  );
}

double totalVignette(Adjustments a) {
  final p = presetById(a.preset);
  return (a.vignette + (p?.vignette ?? 0) * (p == null ? 0 : a.presetStrength)).clamp(0.0, 1.0);
}

ColorFilter adjustmentFilter(Adjustments a) => ColorFilter.matrix(adjustmentMatrix(a));

const gradientBackgrounds = <List<Color>>[
  [Color(0xFF0E3B43), Color(0xFF1B6B73)],
  [Color(0xFFF6D365), Color(0xFFFDA085)],
  [Color(0xFFE0C3FC), Color(0xFF8EC5FC)],
  [Color(0xFF232526), Color(0xFF414345)],
  [Color(0xFFFFECD2), Color(0xFFFCB69F)],
  [Color(0xFF2B5876), Color(0xFF4E4376)],
  [Color(0xFFD4FC79), Color(0xFF96E6A1)],
  [Color(0xFFF5EFE6), Color(0xFFE8DFCA)],
  [Color(0xFF3A1C71), Color(0xFFD76D77), Color(0xFFFFAF7B)],
  [Color(0xFF0F2027), Color(0xFF203A43), Color(0xFF2C5364)],
  [Color(0xFFFBEFD5), Color(0xFFD9B77E)],
  [Color(0xFF134E5E), Color(0xFF71B280)],
];

const swatches = <Color>[
  Colors.white,
  Color(0xFF111111),
  Color(0xFF1E2A5A), // navy (عکس ۱)
  Color(0xFFD7263D), // crimson heart
  Color(0xFF4A3424), // earth brown (عکس ۲)
  Color(0xFF55603A), // olive (عکس ۳)
  Color(0xFFD4A24C), // gold
  Color(0xFF1B6B73), // turquoise
  Color(0xFFF7C6C7),
  Color(0xFFFFE8A3),
  Color(0xFF7B3F61),
  Color(0xFF2E86AB),
  Color(0xFF6A994E),
  Color(0xFFFF7F50),
  Color(0xFF9B5DE5),
  Color(0xFF00BBF9),
  Color(0xFFF15BB5),
  Color(0xFF8D6E63),
];

const textGradients = <List<Color>>[
  [Color(0xFFFFE29A), Color(0xFFD4A24C)],
  [Color(0xFFF15BB5), Color(0xFF9B5DE5)],
  [Color(0xFF00BBF9), Color(0xFF00F5D4)],
  [Color(0xFFFF7F50), Color(0xFFD7263D)],
  [Color(0xFF1E2A5A), Color(0xFF2E86AB)],
  [Color(0xFF6A994E), Color(0xFFD4FC79)],
  [Color(0xFFFFFFFF), Color(0xFFB0B0B0)],
];
