import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

import '../../data/presets.dart';

const kGold = Color(0xFFD4A24C);
const kCoral = Color(0xFFE8485C);
const kBg = Color(0xFF0A1C21);
const kSurface = Color(0xFF12292F);
const kSurface2 = Color(0xFF1A363D);

Future<Color?> pickColor(BuildContext context, Color initial) {
  var c = initial;
  return showDialog<Color>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('انتخاب رنگ'),
      content: SingleChildScrollView(
        child: ColorPicker(
          pickerColor: initial,
          onColorChanged: (v) => c = v,
          enableAlpha: true,
          displayThumbColor: true,
          pickerAreaHeightPercent: .7,
          labelTypes: const [],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c), child: const Text('تأیید')),
      ],
    ),
  );
}

/// Horizontal colour strip: AI-suggested colours first, then swatches, then a
/// full picker.
class ColorStrip extends StatelessWidget {
  final Color? selected;
  final List<Color> suggested;
  final ValueChanged<Color> onPick;
  final bool allowNone;
  final VoidCallback? onNone;
  const ColorStrip({
    super.key,
    required this.selected,
    required this.onPick,
    this.suggested = const [],
    this.allowNone = false,
    this.onNone,
  });

  @override
  Widget build(BuildContext context) {
    Widget dot(Color c, {bool ai = false}) {
      final sel = selected != null && selected!.toARGB32() == c.toARGB32();
      return GestureDetector(
        onTap: () => onPick(c),
        child: Container(
          width: 34,
          height: 34,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: c,
            shape: BoxShape.circle,
            border: Border.all(color: sel ? kGold : Colors.white24, width: sel ? 3 : 1),
          ),
          child: ai ? const Icon(Icons.auto_awesome, size: 14, color: Colors.white70) : null,
        ),
      );
    }

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        children: [
          GestureDetector(
            onTap: () async {
              final c = await pickColor(context, selected ?? Colors.white);
              if (c != null) onPick(c);
            },
            child: Container(
              width: 34,
              height: 34,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(colors: [
                  Colors.red, Colors.yellow, Colors.green, Colors.cyan, Colors.blue, Colors.purple, Colors.red,
                ]),
              ),
              child: const Icon(Icons.add, size: 18, color: Colors.white),
            ),
          ),
          if (allowNone)
            GestureDetector(
              onTap: onNone,
              child: Container(
                width: 34,
                height: 34,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white38)),
                child: const Icon(Icons.block, size: 18, color: Colors.white54),
              ),
            ),
          for (final c in suggested) dot(c, ai: true),
          if (suggested.isNotEmpty) const VerticalDivider(width: 12, indent: 8, endIndent: 8),
          for (final c in swatches) dot(c),
        ],
      ),
    );
  }
}

class LabeledSlider extends StatelessWidget {
  final String label;
  final double value, min, max;
  final ValueChanged<double> onChanged;
  final VoidCallback? onStart;
  const LabeledSlider({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = -1,
    this.max = 1,
    this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      SizedBox(width: 78, child: Text(label, style: const TextStyle(fontSize: 12.5))),
      Expanded(
        child: Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          onChangeStart: onStart == null ? null : (_) => onStart!(),
          onChanged: onChanged,
        ),
      ),
      SizedBox(
        width: 36,
        child: Text(
          (value * (max <= 1.01 ? 100 : 1)).toStringAsFixed(0),
          style: const TextStyle(fontSize: 11, color: Colors.white54),
          textAlign: TextAlign.center,
        ),
      ),
    ]);
  }
}

class ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final Color? color;
  const ToolButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        width: 66,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: active ? kGold.withValues(alpha: .18) : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: color ?? (active ? kGold : Colors.white), size: 24),
          const SizedBox(height: 4),
          Text(label,
              style: TextStyle(fontSize: 11, color: active ? kGold : Colors.white70),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
}

/// Modal progress while running long AI jobs.
Future<T> withProgress<T>(BuildContext context, String text, Future<T> Function() job) async {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(children: [
          const CircularProgressIndicator(),
          const SizedBox(width: 20),
          Expanded(child: Text(text)),
        ]),
      ),
    ),
  );
  // let the dialog paint before heavy synchronous work starts
  await Future.delayed(const Duration(milliseconds: 120));
  try {
    return await job();
  } finally {
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
  }
}
