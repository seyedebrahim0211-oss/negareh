import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:onnxruntime/onnxruntime.dart';

import 'model_manager.dart';

/// A brush stroke in normalized image coordinates (x,y in 0..1, radius
/// relative to image width).
class MaskStroke {
  final List<double> pts; // x0,y0,x1,y1,...
  final double radius;
  MaskStroke(this.pts, this.radius);
}

class _RawImage {
  final Uint8List rgba;
  final int w, h;
  _RawImage(this.rgba, this.w, this.h);
}

class _InpaintPrep {
  final _RawImage image;
  final Uint8List mask; // 1 byte per pixel, full size
  final int cx, cy, cw, ch; // crop rect
  final Float32List inImage; // 1x3x512x512 (0..1)
  final Float32List inMask; // 1x1x512x512 (0/1)
  _InpaintPrep(this.image, this.mask, this.cx, this.cy, this.cw, this.ch, this.inImage, this.inMask);
}

/// Offline computer-vision features powered by ONNX Runtime.
class Vision {
  static const _size = 512;
  static const maxSide = 2048;
  static bool _envReady = false;
  static final Map<String, OrtSession> _sessions = {};

  static Future<OrtSession> _session(ModelInfo m) async {
    if (!_envReady) {
      OrtEnv.instance.init();
      _envReady = true;
    }
    final cached = _sessions[m.id];
    if (cached != null) return cached;
    final file = await ModelManager.fileOf(m);
    final opts = OrtSessionOptions()
      ..setIntraOpNumThreads(math.max(1, math.min(4, Platform.numberOfProcessors)));
    final s = OrtSession.fromFile(file, opts);
    _sessions[m.id] = s;
    return s;
  }

  static void releaseAll() {
    for (final s in _sessions.values) {
      s.release();
    }
    _sessions.clear();
  }

  // ------------------------------------------------------------------ inpaint

  /// Removes the painted object. Uses LaMa when downloaded, otherwise a fast
  /// classical fill. Returns JPEG bytes of the full (possibly downsized) image.
  static Future<Uint8List> removeObject(Uint8List photo, List<MaskStroke> strokes,
      {required bool useAi}) async {
    final flat = strokes.map((s) => [s.radius, ...s.pts]).toList();
    final prep = await Isolate.run(() => _prepInpaint(photo, flat));
    if (prep == null) throw Exception('ماسکی انتخاب نشده است');

    if (!useAi) {
      return Isolate.run(() => _classicFill(prep));
    }
    final session = await _session(ModelManager.lama);
    final names = session.inputNames;
    final imgName = names.firstWhere((n) => !n.toLowerCase().contains('mask'), orElse: () => names.first);
    final maskName = names.firstWhere((n) => n.toLowerCase().contains('mask'), orElse: () => names.last);
    final tImg = OrtValueTensor.createTensorWithDataList(prep.inImage, [1, 3, _size, _size]);
    final tMask = OrtValueTensor.createTensorWithDataList(prep.inMask, [1, 1, _size, _size]);
    final run = OrtRunOptions();
    final outs = session.run(run, {imgName: tImg, maskName: tMask});
    final out = _flatten(outs.first?.value);
    tImg.release();
    tMask.release();
    run.release();
    for (final o in outs) {
      o?.release();
    }
    return Isolate.run(() => _compositeInpaint(prep, out));
  }

  static _InpaintPrep? _prepInpaint(Uint8List photo, List<List<double>> strokes) {
    var src = img.decodeImage(photo);
    if (src == null) return null;
    src = img.bakeOrientation(src);
    if (math.max(src.width, src.height) > maxSide) {
      src = src.width >= src.height
          ? img.copyResize(src, width: maxSide, interpolation: img.Interpolation.cubic)
          : img.copyResize(src, height: maxSide, interpolation: img.Interpolation.cubic);
    }
    final w = src.width, h = src.height;
    final mask = img.Image(width: w, height: h, numChannels: 1);
    for (final s in strokes) {
      final r = math.max(2, (s[0] * w).round());
      for (var i = 1; i + 1 < s.length; i += 2) {
        final x = (s[i] * w).round(), y = (s[i + 1] * h).round();
        img.fillCircle(mask, x: x, y: y, radius: r, color: img.ColorUint8.rgb(255, 255, 255));
        if (i + 3 < s.length) {
          // fill gaps between successive points
          final nx = (s[i + 2] * w).round(), ny = (s[i + 3] * h).round();
          final steps = (math.sqrt(math.pow(nx - x, 2) + math.pow(ny - y, 2)) / math.max(1, r / 2)).ceil();
          for (var k = 1; k < steps; k++) {
            final t = k / steps;
            img.fillCircle(mask,
                x: (x + (nx - x) * t).round(),
                y: (y + (ny - y) * t).round(),
                radius: r,
                color: img.ColorUint8.rgb(255, 255, 255));
          }
        }
      }
    }
    // bounding box
    var minX = w, minY = h, maxX = -1, maxY = -1;
    final m = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (mask.getPixel(x, y).r > 127) {
          m[y * w + x] = 1;
          if (x < minX) minX = x;
          if (y < minY) minY = y;
          if (x > maxX) maxX = x;
          if (y > maxY) maxY = y;
        }
      }
    }
    if (maxX < 0) return null;
    // square crop with generous context around the mask
    final bw = maxX - minX + 1, bh = maxY - minY + 1;
    var side = (math.max(bw, bh) * 2.2).round();
    side = math.max(side, math.min(math.min(w, h), 384));
    side = math.min(side, math.max(w, h));
    final cw = math.min(side, w), ch = math.min(side, h);
    final cx = ((minX + maxX) / 2 - cw / 2).round().clamp(0, w - cw);
    final cy = ((minY + maxY) / 2 - ch / 2).round().clamp(0, h - ch);

    final crop = img.copyCrop(src, x: cx, y: cy, width: cw, height: ch);
    final cr = img.copyResize(crop, width: _size, height: _size, interpolation: img.Interpolation.cubic);
    final inImage = Float32List(3 * _size * _size);
    final inMask = Float32List(_size * _size);
    const plane = _size * _size;
    for (var y = 0; y < _size; y++) {
      for (var x = 0; x < _size; x++) {
        final p = cr.getPixel(x, y);
        final i = y * _size + x;
        inImage[i] = p.r / 255;
        inImage[plane + i] = p.g / 255;
        inImage[2 * plane + i] = p.b / 255;
        final sx = cx + (x * cw / _size).floor(), sy = cy + (y * ch / _size).floor();
        inMask[i] = m[sy * w + sx] == 1 ? 1 : 0;
      }
    }
    // dilate the model mask by 1 step so edges of the object are covered
    final dil = Float32List.fromList(inMask);
    for (var y = 1; y < _size - 1; y++) {
      for (var x = 1; x < _size - 1; x++) {
        final i = y * _size + x;
        if (inMask[i] == 0 &&
            (inMask[i - 1] == 1 || inMask[i + 1] == 1 || inMask[i - _size] == 1 || inMask[i + _size] == 1)) {
          dil[i] = 1;
        }
      }
    }
    for (var i = 0; i < plane; i++) {
      if (dil[i] == 1) {
        inImage[i] = 0;
        inImage[plane + i] = 0;
        inImage[2 * plane + i] = 0;
      }
    }
    final rgba = src.convert(numChannels: 4).getBytes(order: img.ChannelOrder.rgba);
    return _InpaintPrep(_RawImage(rgba, w, h), m, cx, cy, cw, ch, inImage, dil);
  }

  static Uint8List _compositeInpaint(_InpaintPrep p, Float32List out) {
    const plane = _size * _size;
    var maxV = 0.0;
    for (var i = 0; i < out.length; i += 97) {
      if (out[i] > maxV) maxV = out[i];
    }
    final k = maxV <= 1.5 ? 255.0 : 1.0; // model may output 0..1 or 0..255
    final res = img.Image(width: _size, height: _size);
    for (var y = 0; y < _size; y++) {
      for (var x = 0; x < _size; x++) {
        final i = y * _size + x;
        res.setPixelRgb(x, y, (out[i] * k).clamp(0, 255), (out[plane + i] * k).clamp(0, 255),
            (out[2 * plane + i] * k).clamp(0, 255));
      }
    }
    final patch = img.copyResize(res, width: p.cw, height: p.ch, interpolation: img.Interpolation.cubic);
    return _blend(p, patch);
  }

  /// Fast fallback without a model: multi-pass diffusion fill.
  static Uint8List _classicFill(_InpaintPrep p) {
    final src = img.Image.fromBytes(width: p.image.w, height: p.image.h, bytes: p.image.rgba.buffer, numChannels: 4);
    final crop = img.copyCrop(src, x: p.cx, y: p.cy, width: p.cw, height: p.ch);
    final scale = math.min(1.0, 220 / math.max(p.cw, p.ch));
    final sw = math.max(8, (p.cw * scale).round()), sh = math.max(8, (p.ch * scale).round());
    final small = img.copyResize(crop, width: sw, height: sh, interpolation: img.Interpolation.average);
    final r = Float32List(sw * sh), g = Float32List(sw * sh), b = Float32List(sw * sh);
    final hole = Uint8List(sw * sh);
    for (var y = 0; y < sh; y++) {
      for (var x = 0; x < sw; x++) {
        final i = y * sw + x;
        final px = small.getPixel(x, y);
        r[i] = px.r.toDouble();
        g[i] = px.g.toDouble();
        b[i] = px.b.toDouble();
        // generous hole: any masked pixel in the source block
        final x0 = p.cx + (x / scale).floor(), y0 = p.cy + (y / scale).floor();
        final x1 = math.min(p.image.w - 1, p.cx + ((x + 1) / scale).ceil());
        final y1 = math.min(p.image.h - 1, p.cy + ((y + 1) / scale).ceil());
        var hit = 0;
        for (var yy = y0; yy <= y1 && hit == 0; yy++) {
          for (var xx = x0; xx <= x1; xx++) {
            if (p.mask[yy * p.image.w + xx] == 1) {
              hit = 1;
              break;
            }
          }
        }
        hole[i] = hit;
      }
    }
    // dilate hole once
    final h2 = Uint8List.fromList(hole);
    for (var y = 1; y < sh - 1; y++) {
      for (var x = 1; x < sw - 1; x++) {
        final i = y * sw + x;
        if (hole[i - 1] == 1 || hole[i + 1] == 1 || hole[i - sw] == 1 || hole[i + sw] == 1) h2[i] = 1;
      }
    }
    for (var it = 0; it < 600; it++) {
      for (var y = 0; y < sh; y++) {
        for (var x = 0; x < sw; x++) {
          final i = y * sw + x;
          if (h2[i] == 0) continue;
          double sr = 0, sg = 0, sb = 0;
          var c = 0;
          void add(int j) {
            sr += r[j];
            sg += g[j];
            sb += b[j];
            c++;
          }
          if (x > 0) add(i - 1);
          if (x < sw - 1) add(i + 1);
          if (y > 0) add(i - sw);
          if (y < sh - 1) add(i + sw);
          if (c > 0) {
            r[i] = sr / c;
            g[i] = sg / c;
            b[i] = sb / c;
          }
        }
      }
    }
    final rnd = math.Random(3);
    final out = img.Image(width: sw, height: sh);
    for (var y = 0; y < sh; y++) {
      for (var x = 0; x < sw; x++) {
        final i = y * sw + x;
        final n = h2[i] == 1 ? (rnd.nextDouble() - .5) * 6 : 0;
        out.setPixelRgb(x, y, (r[i] + n).clamp(0, 255), (g[i] + n).clamp(0, 255), (b[i] + n).clamp(0, 255));
      }
    }
    final patch = img.copyResize(out, width: p.cw, height: p.ch, interpolation: img.Interpolation.cubic);
    return _blend(p, patch);
  }

  static Uint8List _blend(_InpaintPrep p, img.Image patch) {
    final w = p.image.w;
    // feathered alpha from the (dilated) mask inside the crop
    final alpha = img.Image(width: p.cw, height: p.ch, numChannels: 1);
    for (var y = 0; y < p.ch; y++) {
      for (var x = 0; x < p.cw; x++) {
        if (p.mask[(p.cy + y) * w + p.cx + x] == 1) alpha.setPixelR(x, y, 255);
      }
    }
    final grow = math.max(3, (math.max(p.cw, p.ch) / 120).round());
    final soft = img.gaussianBlur(_dilate(alpha, grow), radius: grow);
    final rgba = Uint8List.fromList(p.image.rgba);
    for (var y = 0; y < p.ch; y++) {
      for (var x = 0; x < p.cw; x++) {
        final a = math.min(1.0, soft.getPixel(x, y).r / 255 * 1.6);
        if (a <= 0) continue;
        final i = ((p.cy + y) * w + p.cx + x) * 4;
        final q = patch.getPixel(x, y);
        rgba[i] = (rgba[i] * (1 - a) + q.r * a).round();
        rgba[i + 1] = (rgba[i + 1] * (1 - a) + q.g * a).round();
        rgba[i + 2] = (rgba[i + 2] * (1 - a) + q.b * a).round();
      }
    }
    final full = img.Image.fromBytes(width: w, height: p.image.h, bytes: rgba.buffer, numChannels: 4);
    return Uint8List.fromList(img.encodeJpg(full, quality: 95));
  }

  static img.Image _dilate(img.Image m, int r) {
    final out = img.Image(width: m.width, height: m.height, numChannels: 1);
    for (var y = 0; y < m.height; y++) {
      for (var x = 0; x < m.width; x++) {
        if (m.getPixel(x, y).r > 127) {
          img.fillCircle(out, x: x, y: y, radius: r, color: img.ColorUint8.rgb(255, 255, 255));
        }
      }
    }
    return out;
  }

  // ------------------------------------------------------- subject (U²-Net)

  /// Returns an alpha matte (0..255, full image size) of the main subject.
  static Future<SubjectMatte> subjectMatte(Uint8List photo) async {
    const s = 320;
    final prep = await Isolate.run(() {
      var src = img.decodeImage(photo)!;
      src = img.bakeOrientation(src);
      if (math.max(src.width, src.height) > maxSide) {
        src = src.width >= src.height
            ? img.copyResize(src, width: maxSide)
            : img.copyResize(src, height: maxSide);
      }
      final r = img.copyResize(src, width: s, height: s, interpolation: img.Interpolation.cubic);
      var mx = 1e-6;
      for (final p in r) {
        mx = math.max(mx, math.max(p.r.toDouble(), math.max(p.g.toDouble(), p.b.toDouble())));
      }
      const mean = [.485, .456, .406], std = [.229, .224, .225];
      final data = Float32List(3 * s * s);
      for (var y = 0; y < s; y++) {
        for (var x = 0; x < s; x++) {
          final p = r.getPixel(x, y);
          final i = y * s + x;
          data[i] = (p.r / mx - mean[0]) / std[0];
          data[s * s + i] = (p.g / mx - mean[1]) / std[1];
          data[2 * s * s + i] = (p.b / mx - mean[2]) / std[2];
        }
      }
      return (data, src.convert(numChannels: 4).getBytes(order: img.ChannelOrder.rgba), src.width, src.height);
    });

    final session = await _session(ModelManager.u2net);
    final t = OrtValueTensor.createTensorWithDataList(prep.$1, [1, 3, s, s]);
    final run = OrtRunOptions();
    final outs = session.run(run, {session.inputNames.first: t});
    final pred = _flatten(outs.first?.value);
    t.release();
    run.release();
    for (final o in outs) {
      o?.release();
    }
    final w = prep.$3, h = prep.$4;
    final alpha = await Isolate.run(() {
      var mn = double.infinity, mx = -double.infinity;
      for (final v in pred) {
        if (v < mn) mn = v;
        if (v > mx) mx = v;
      }
      final m = img.Image(width: s, height: s, numChannels: 1);
      for (var y = 0; y < s; y++) {
        for (var x = 0; x < s; x++) {
          final v = (pred[y * s + x] - mn) / math.max(1e-6, mx - mn);
          // sharpen the matte a little
          final a = ((v - .35) / .4).clamp(0.0, 1.0);
          m.setPixelR(x, y, (a * 255).round());
        }
      }
      final big = img.copyResize(m, width: w, height: h, interpolation: img.Interpolation.cubic);
      final out = Uint8List(w * h);
      var i = 0;
      for (final p in big) {
        out[i++] = p.r.toInt().clamp(0, 255);
      }
      return out;
    });
    return SubjectMatte(prep.$2, alpha, w, h);
  }

  static Float32List _flatten(Object? v) {
    final out = <double>[];
    void walk(Object? e) {
      if (e is num) {
        out.add(e.toDouble());
      } else if (e is List) {
        for (final x in e) {
          walk(x);
        }
      }
    }

    if (v is Float32List) return v;
    walk(v);
    return Float32List.fromList(out);
  }
}

class SubjectMatte {
  final Uint8List rgba;
  final Uint8List alpha;
  final int w, h;
  SubjectMatte(this.rgba, this.alpha, this.w, this.h);

  /// PNG of the subject only (transparent background) — used for the
  /// "text behind subject" effect.
  Future<Uint8List> cutoutPng() {
    final rgba = this.rgba, alpha = this.alpha, w = this.w, h = this.h;
    return Isolate.run(() {
      final b = Uint8List.fromList(rgba);
      for (var i = 0; i < w * h; i++) {
        b[i * 4 + 3] = alpha[i];
      }
      return Uint8List.fromList(img.encodePng(img.Image.fromBytes(width: w, height: h, bytes: b.buffer, numChannels: 4)));
    });
  }

  /// Replaces the background with a colour, or blurs it (portrait mode) when
  /// [color] is null.
  Future<Uint8List> composite({int? color, double blur = 14}) {
    final rgba = this.rgba, alpha = this.alpha, w = this.w, h = this.h;
    return Isolate.run(() {
      final src = img.Image.fromBytes(width: w, height: h, bytes: Uint8List.fromList(rgba).buffer, numChannels: 4);
      img.Image bg;
      if (color == null) {
        final small = img.copyResize(src, width: math.max(16, w ~/ 4));
        final blurred = img.gaussianBlur(small, radius: math.max(2, (blur / 4).round()));
        bg = img.copyResize(blurred, width: w, height: h, interpolation: img.Interpolation.linear);
      } else {
        bg = img.Image(width: w, height: h);
        img.fill(bg, color: img.ColorUint8.rgb((color >> 16) & 255, (color >> 8) & 255, color & 255));
      }
      final out = img.Image(width: w, height: h);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final a = alpha[y * w + x] / 255;
          final f = src.getPixel(x, y), q = bg.getPixel(x, y);
          out.setPixelRgb(x, y, f.r * a + q.r * (1 - a), f.g * a + q.g * (1 - a), f.b * a + q.b * (1 - a));
        }
      }
      return Uint8List.fromList(img.encodeJpg(out, quality: 95));
    });
  }
}
