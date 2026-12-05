import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/ai/model_manager.dart';
import '../../core/ai/vision.dart';
import '../widgets/common.dart';
import 'model_download.dart';

/// "پاک‌کن جادویی": paint over an object and remove it with on-device AI.
class EraserPage extends StatefulWidget {
  final Uint8List image;
  final int w, h;
  const EraserPage({super.key, required this.image, required this.w, required this.h});

  @override
  State<EraserPage> createState() => _EraserPageState();
}

class _EraserPageState extends State<EraserPage> {
  late Uint8List current = widget.image;
  late int iw = widget.w, ih = widget.h;
  final List<Uint8List> history = [];
  final List<MaskStroke> strokes = [];
  List<double>? live;
  double brush = .045; // relative to image width
  bool working = false;
  Rect imageRect = Rect.zero;

  Offset? _toImage(Offset local) {
    if (!imageRect.contains(local)) return null;
    return Offset((local.dx - imageRect.left) / imageRect.width, (local.dy - imageRect.top) / imageRect.height);
  }

  Future<void> _run() async {
    if (strokes.isEmpty) {
      toast(context, 'روی شیء موردنظر با انگشت رنگ بکشید');
      return;
    }
    var useAi = await ModelManager.isReady(ModelManager.lama);
    if (!useAi && mounted) {
      final choice = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('مدل هوش مصنوعی حذف شیء'),
          content: Text(
            'برای بهترین کیفیت، مدل LaMa (حدود ${ModelManager.lama.approxMb} مگابایت) یک‌بار دانلود می‌شود '
            'و از آن به بعد کاملاً آفلاین کار می‌کند.\n\nمی‌توانید فعلاً از حذف سریع (بدون مدل) استفاده کنید.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, 'fast'), child: const Text('حذف سریع')),
            FilledButton(onPressed: () => Navigator.pop(ctx, 'dl'), child: const Text('دانلود مدل')),
          ],
        ),
      );
      if (choice == null) return;
      if (choice == 'dl') {
        if (!mounted) return;
        useAi = await downloadModelDialog(context, ModelManager.lama);
        if (!useAi) return;
      }
    }
    setState(() => working = true);
    try {
      final out = await Vision.removeObject(current, List.of(strokes), useAi: useAi);
      final decoded = await decodeImageFromList(out);
      history.add(current);
      setState(() {
        current = out;
        iw = decoded.width;
        ih = decoded.height;
        strokes.clear();
      });
    } catch (e) {
      if (mounted) toast(context, 'خطا: $e');
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('پاک‌کن جادویی'),
        actions: [
          IconButton(
            tooltip: 'بازگشت',
            icon: const Icon(Icons.undo),
            onPressed: history.isEmpty || working
                ? null
                : () async {
                    final prev = history.removeLast();
                    final d = await decodeImageFromList(prev);
                    setState(() {
                      current = prev;
                      iw = d.width;
                      ih = d.height;
                    });
                  },
          ),
          IconButton(
            tooltip: 'تأیید',
            icon: const Icon(Icons.check, color: kGold),
            onPressed: working ? null : () => Navigator.pop(context, current),
          ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: LayoutBuilder(builder: (context, box) {
            final scale = (box.maxWidth / iw).clamp(0.0, box.maxHeight / ih);
            final s = scale < box.maxHeight / ih ? scale : box.maxHeight / ih;
            final dw = iw * s, dh = ih * s;
            imageRect = Rect.fromLTWH((box.maxWidth - dw) / 2, (box.maxHeight - dh) / 2, dw, dh);
            return GestureDetector(
              onPanStart: working
                  ? null
                  : (d) {
                      final p = _toImage(d.localPosition);
                      if (p == null) return;
                      live = [p.dx, p.dy];
                      strokes.add(MaskStroke(live!, brush));
                      setState(() {});
                    },
              onPanUpdate: working
                  ? null
                  : (d) {
                      final p = _toImage(d.localPosition);
                      if (p == null || live == null) return;
                      live!..add(p.dx)..add(p.dy);
                      setState(() {});
                    },
              onPanEnd: (_) => live = null,
              child: Stack(children: [
                Positioned.fromRect(rect: imageRect, child: Image.memory(current, fit: BoxFit.fill, gaplessPlayback: true)),
                Positioned.fromRect(
                  rect: imageRect,
                  child: CustomPaint(painter: _MaskPainter(strokes)),
                ),
                if (working)
                  const Positioned.fill(
                    child: ColoredBox(
                      color: Colors.black45,
                      child: Center(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 12),
                          Text('هوش مصنوعی در حال بازسازی تصویر...'),
                        ]),
                      ),
                    ),
                  ),
              ]),
            );
          }),
        ),
        Container(
          color: kSurface,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            LabeledSlider(label: 'اندازه قلم', value: brush, min: .01, max: .15, onChanged: (v) => setState(() => brush = v)),
            Row(children: [
              OutlinedButton.icon(
                onPressed: strokes.isEmpty || working ? null : () => setState(strokes.clear),
                icon: const Icon(Icons.layers_clear),
                label: const Text('پاک کردن قلم'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: working ? null : _run,
                  icon: const Icon(Icons.auto_fix_high),
                  label: const Text('حذف با هوش مصنوعی'),
                ),
              ),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _MaskPainter extends CustomPainter {
  final List<MaskStroke> strokes;
  _MaskPainter(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in strokes) {
      final p = Paint()
        ..color = const Color(0x88E8485C)
        ..strokeWidth = s.radius * size.width * 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final path = Path();
      for (var i = 0; i + 1 < s.pts.length; i += 2) {
        final o = Offset(s.pts[i] * size.width, s.pts[i + 1] * size.height);
        if (i == 0) {
          path.moveTo(o.dx, o.dy);
          path.lineTo(o.dx + .1, o.dy);
        } else {
          path.lineTo(o.dx, o.dy);
        }
      }
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant _MaskPainter old) => true;
}
