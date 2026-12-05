import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:image/image.dart' as img;

/// Result of the on-device photo analysis.
class PhotoAnalysis {
  final List<Color> palette; // dominant colours, most frequent first
  final List<Color> textColors; // harmonious, readable text colours
  final Color accent; // complementary accent for hearts/underlines
  final double bestY; // normalized vertical centre of the calmest area
  final double bestRegionLuma; // 0..1 brightness of that area
  final double exposure, contrast, saturation, warmth; // auto-enhance values
  final String mood; // 'bright' | 'dark' | 'warm' | 'cool' | 'pastel'

  const PhotoAnalysis({
    required this.palette,
    required this.textColors,
    required this.accent,
    required this.bestY,
    required this.bestRegionLuma,
    required this.exposure,
    required this.contrast,
    required this.saturation,
    required this.warmth,
    required this.mood,
  });

  String get suggestedPreset {
    switch (mood) {
      case 'warm':
        return 'gold';
      case 'pastel':
        return 'sunset';
      case 'dark':
        return 'clear';
      case 'cool':
        return 'turquoise';
      default:
        return 'matte';
    }
  }
}

class Analyzer {
  static Future<PhotoAnalysis?> analyze(Uint8List bytes) =>
      Isolate.run(() => _analyze(bytes));

  static PhotoAnalysis? _analyze(Uint8List bytes) {
    final src = img.decodeImage(bytes);
    if (src == null) return null;
    final small = img.copyResize(src, width: 72, interpolation: img.Interpolation.average);
    final w = small.width, h = small.height;

    final px = <List<double>>[];
    double sumL = 0, sumL2 = 0, sumS = 0, sumR = 0, sumB = 0;
    final lum = List<double>.filled(w * h, 0);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final p = small.getPixel(x, y);
        final r = p.r / 255, g = p.g / 255, b = p.b / 255;
        px.add([r, g, b]);
        final l = .2126 * r + .7152 * g + .0722 * b;
        lum[y * w + x] = l;
        sumL += l;
        sumL2 += l * l;
        final mx = math.max(r, math.max(g, b)), mn = math.min(r, math.min(g, b));
        sumS += mx == 0 ? 0 : (mx - mn) / mx;
        sumR += r;
        sumB += b;
      }
    }
    final n = px.length.toDouble();
    final meanL = sumL / n;
    final stdL = math.sqrt(math.max(0, sumL2 / n - meanL * meanL));
    final meanS = sumS / n;
    final warmBias = (sumR - sumB) / n; // >0 warm

    // ---- palette (k-means, k = 6)
    final palette = _kmeans(px, 6);

    // ---- calmest horizontal band for text (low detail = low gradient energy)
    const bands = 10;
    final energy = List<double>.filled(bands, 0);
    final bandLuma = List<double>.filled(bands, 0);
    final bandCount = List<int>.filled(bands, 0);
    for (var y = 1; y < h - 1; y++) {
      final bi = (y * bands / h).floor().clamp(0, bands - 1);
      for (var x = 1; x < w - 1; x++) {
        final gx = lum[y * w + x + 1] - lum[y * w + x - 1];
        final gy = lum[(y + 1) * w + x] - lum[(y - 1) * w + x];
        energy[bi] += gx.abs() + gy.abs();
        bandLuma[bi] += lum[y * w + x];
        bandCount[bi]++;
      }
    }
    var best = 2;
    var bestScore = double.infinity;
    for (var i = 1; i < bands - 1; i++) {
      // prefer the upper part slightly (sky), avoid the very edges
      final e = (energy[i] + energy[i - 1] * .5 + energy[i + 1] * .5) / math.max(1, bandCount[i]);
      final score = e * (1 + i * .04);
      if (score < bestScore) {
        bestScore = score;
        best = i;
      }
    }
    final bestY = (best + .5) / bands;
    final regionL = bandCount[best] == 0 ? meanL : bandLuma[best] / bandCount[best];

    // ---- harmonious text colours: palette hues pushed to readable lightness
    final textColors = <Color>[];
    final darkText = regionL > .5;
    final byChroma = [...palette]..sort((a, b) => _chroma(b).compareTo(_chroma(a)));
    for (final c in byChroma) {
      final hsl = _toHsl(c);
      final l = darkText ? .2 : .92;
      final s = math.min(.75, hsl[1] * 1.1 + .1);
      textColors.add(_fromHsl(hsl[0], s, l));
    }
    textColors.add(darkText ? const Color(0xFF1A1A1A) : const Color(0xFFFFFFFF));
    final main = byChroma.first;
    final mh = _toHsl(main);
    final accent = _fromHsl((mh[0] + 180) % 360, .7, darkText ? .45 : .6);

    // ---- auto enhance (gentle; keeps the photo's own character)
    final exposure = ((.48 - meanL) * 1.2).clamp(-.35, .45);
    final contrast = ((.22 - stdL) * 1.5).clamp(-.15, .3);
    final saturation = ((.38 - meanS) * .9).clamp(-.1, .35);
    final warmth = (-warmBias * .6).clamp(-.25, .25);

    String mood;
    if (meanL < .3) {
      mood = 'dark';
    } else if (meanS < .22 && meanL > .55) {
      mood = 'pastel';
    } else if (warmBias > .06) {
      mood = 'warm';
    } else if (warmBias < -.04) {
      mood = 'cool';
    } else {
      mood = 'bright';
    }

    return PhotoAnalysis(
      palette: palette,
      textColors: textColors.take(6).toList(),
      accent: accent,
      bestY: bestY,
      bestRegionLuma: regionL,
      exposure: exposure.toDouble(),
      contrast: contrast.toDouble(),
      saturation: saturation.toDouble(),
      warmth: warmth.toDouble(),
      mood: mood,
    );
  }

  static List<Color> _kmeans(List<List<double>> px, int k) {
    final rnd = math.Random(7);
    final centers = List.generate(k, (_) => List<double>.from(px[rnd.nextInt(px.length)]));
    final assign = List<int>.filled(px.length, 0);
    for (var it = 0; it < 12; it++) {
      for (var i = 0; i < px.length; i++) {
        var bi = 0;
        var bd = double.infinity;
        for (var c = 0; c < k; c++) {
          final d = _d2(px[i], centers[c]);
          if (d < bd) {
            bd = d;
            bi = c;
          }
        }
        assign[i] = bi;
      }
      final sums = List.generate(k, (_) => [0.0, 0.0, 0.0, 0.0]);
      for (var i = 0; i < px.length; i++) {
        final s = sums[assign[i]];
        s[0] += px[i][0];
        s[1] += px[i][1];
        s[2] += px[i][2];
        s[3] += 1;
      }
      for (var c = 0; c < k; c++) {
        if (sums[c][3] > 0) {
          centers[c] = [sums[c][0] / sums[c][3], sums[c][1] / sums[c][3], sums[c][2] / sums[c][3]];
        }
      }
    }
    final counts = List<int>.filled(k, 0);
    for (final a in assign) {
      counts[a]++;
    }
    final idx = List.generate(k, (i) => i)..sort((a, b) => counts[b].compareTo(counts[a]));
    return idx
        .where((i) => counts[i] > 0)
        .map((i) => Color.fromARGB(255, (centers[i][0] * 255).round(), (centers[i][1] * 255).round(),
            (centers[i][2] * 255).round()))
        .toList();
  }

  static double _d2(List<double> a, List<double> b) {
    final dr = a[0] - b[0], dg = a[1] - b[1], db = a[2] - b[2];
    return dr * dr + dg * dg + db * db;
  }

  static double _chroma(Color c) {
    final r = c.r, g = c.g, b = c.b;
    return math.max(r, math.max(g, b)) - math.min(r, math.min(g, b));
  }

  static List<double> _toHsl(Color c) {
    final r = c.r, g = c.g, b = c.b;
    final mx = math.max(r, math.max(g, b)), mn = math.min(r, math.min(g, b));
    final l = (mx + mn) / 2;
    double h = 0, s = 0;
    if (mx != mn) {
      final d = mx - mn;
      s = l > .5 ? d / (2 - mx - mn) : d / (mx + mn);
      if (mx == r) {
        h = ((g - b) / d + (g < b ? 6 : 0));
      } else if (mx == g) {
        h = (b - r) / d + 2;
      } else {
        h = (r - g) / d + 4;
      }
      h *= 60;
    }
    return [h, s, l];
  }

  static Color _fromHsl(double h, double s, double l) {
    final c = (1 - (2 * l - 1).abs()) * s;
    final x = c * (1 - ((h / 60) % 2 - 1).abs());
    final m = l - c / 2;
    double r = 0, g = 0, b = 0;
    if (h < 60) {
      r = c; g = x;
    } else if (h < 120) {
      r = x; g = c;
    } else if (h < 180) {
      g = c; b = x;
    } else if (h < 240) {
      g = x; b = c;
    } else if (h < 300) {
      r = x; b = c;
    } else {
      r = c; b = x;
    }
    return Color.fromARGB(255, ((r + m) * 255).round(), ((g + m) * 255).round(), ((b + m) * 255).round());
  }

  /// WCAG contrast ratio between two colours.
  static double contrastRatio(Color a, Color b) {
    double lin(double v) => v <= .03928 ? v / 12.92 : math.pow((v + .055) / 1.055, 2.4).toDouble();
    double lum(Color c) => .2126 * lin(c.r) + .7152 * lin(c.g) + .0722 * lin(c.b);
    final la = lum(a), lb = lum(b);
    return (math.max(la, lb) + .05) / (math.min(la, lb) + .05);
  }
}
