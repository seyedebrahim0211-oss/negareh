import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/models.dart';
import '../../data/icons.dart';
import '../../data/presets.dart';
import '../../data/templates.dart';
import '../widgets/common.dart';
import 'editor_controller.dart';

// ------------------------------------------------------------------ filters
class FilterPanel extends StatelessWidget {
  final EditorController c;
  const FilterPanel(this.c, {super.key});

  @override
  Widget build(BuildContext context) {
    final a = c.doc.adj;
    final aiPreset = c.analysis?.suggestedPreset;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        height: 104,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(8), children: [
          _tile(context, null, 'بدون فیلتر', a.preset == null, false),
          for (final p in presets) _tile(context, p, p.name, a.preset == p.id, p.id == aiPreset),
        ]),
      ),
      if (a.preset != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: LabeledSlider(
            label: 'شدت فیلتر',
            value: a.presetStrength,
            min: 0,
            max: 1,
            onStart: c.snapshot,
            onChanged: (v) => c.update(() => a.presetStrength = v),
          ),
        ),
    ]);
  }

  Widget _tile(BuildContext context, ColorPreset? p, String name, bool sel, bool ai) {
    final adj = Adjustments()..preset = p?.id;
    final img = c.doc.image;
    return GestureDetector(
      onTap: () => c.change(() {
        c.doc.adj.preset = p?.id;
        c.doc.adj.presetStrength = 1;
      }),
      child: Container(
        width: 70,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: sel ? kGold : Colors.transparent, width: 2.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(fit: StackFit.expand, children: [
              ColorFiltered(
                colorFilter: adjustmentFilter(adj),
                child: img != null
                    ? Image.memory(img, fit: BoxFit.cover, cacheWidth: 160, gaplessPlayback: true)
                    : DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: c.doc.bgGradient))),
              ),
              if (ai)
                const Positioned(
                  top: 2,
                  left: 2,
                  child: Icon(Icons.auto_awesome, size: 16, color: kGold),
                ),
            ]),
          ),
          const SizedBox(height: 4),
          Text(name, style: TextStyle(fontSize: 10.5, color: sel ? kGold : Colors.white70), maxLines: 1),
        ]),
      ),
    );
  }
}

// ------------------------------------------------------------------ adjust
class AdjustPanel extends StatelessWidget {
  final EditorController c;
  const AdjustPanel(this.c, {super.key});

  @override
  Widget build(BuildContext context) {
    final a = c.doc.adj;
    Widget s(String label, double v, void Function(double) set, {double min = -1, double max = 1}) => LabeledSlider(
          label: label,
          value: v,
          min: min,
          max: max,
          onStart: c.snapshot,
          onChanged: (x) => c.update(() => set(x)),
        );
    return ListView(padding: const EdgeInsets.symmetric(horizontal: 12), children: [
      Row(children: [
        Expanded(
          child: FilledButton.icon(
            icon: const Icon(Icons.auto_fix_high),
            label: const Text('اصلاح رنگ خودکار'),
            onPressed: c.analysis == null
                ? null
                : () => c.change(() {
                      final an = c.analysis!;
                      a
                        ..exposure = an.exposure
                        ..contrast = an.contrast
                        ..saturation = an.saturation
                        ..warmth = an.warmth;
                    }),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton(onPressed: () => c.change(a.reset), child: const Text('بازنشانی')),
      ]),
      s('نور', a.exposure, (v) => a.exposure = v),
      s('کنتراست', a.contrast, (v) => a.contrast = v),
      s('اشباع رنگ', a.saturation, (v) => a.saturation = v),
      s('گرما', a.warmth, (v) => a.warmth = v),
      s('ته‌رنگ', a.tint, (v) => a.tint = v),
      s('هایلایت', a.highlights, (v) => a.highlights = v),
      s('مات (Fade)', a.fade, (v) => a.fade = v, min: 0),
      s('وینیت', a.vignette, (v) => a.vignette = v, min: 0),
      s('تیرگی برای متن', a.dim, (v) => a.dim = v, min: 0),
      s('محو پس‌زمینه', a.blur, (v) => a.blur = v, min: 0),
    ]);
  }
}

// ------------------------------------------------------------------ icons
class IconsPanel extends StatefulWidget {
  final EditorController c;
  const IconsPanel(this.c, {super.key});
  @override
  State<IconsPanel> createState() => _IconsPanelState();
}

class _IconsPanelState extends State<IconsPanel> {
  String cat = 'همه';

  @override
  Widget build(BuildContext context) {
    final list = cat == 'همه' ? icons : icons.where((i) => i.category == cat).toList();
    final an = widget.c.analysis;
    return Column(children: [
      SizedBox(
        height: 44,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(4), children: [
          for (final k in iconCategories)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: ChoiceChip(label: Text(k), selected: k == cat, onSelected: (_) => setState(() => cat = k)),
            ),
        ]),
      ),
      Expanded(
        child: GridView.builder(
          padding: const EdgeInsets.all(8),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 70, mainAxisSpacing: 8, crossAxisSpacing: 8),
          itemCount: list.length,
          itemBuilder: (_, i) {
            final d = list[i];
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => widget.c.addLayer(IconLayer(
                iconId: d.id,
                color: an?.textColors.first ?? Colors.white,
                color2: an?.accent ?? kCoral,
                size: d.aspect > 2 ? .5 : .2,
                pos: Offset(.5, an?.bestY ?? .4),
              )),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: kSurface2, borderRadius: BorderRadius.circular(12)),
                child: SvgPicture.string(d.svg(Colors.white, kCoral, 4)),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

// ------------------------------------------------------------------ templates
class TemplatesPanel extends StatelessWidget {
  final EditorController c;
  const TemplatesPanel(this.c, {super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(8), children: [
        for (final t in templates)
          GestureDetector(
            onTap: () => c.applyTemplate(t),
            child: Container(
              width: 80,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(colors: t.preview, begin: Alignment.topRight, end: Alignment.bottomLeft),
              ),
              alignment: Alignment.center,
              padding: const EdgeInsets.all(6),
              child: Text(
                t.name,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold, shadows: [Shadow(blurRadius: 6)]),
              ),
            ),
          ),
      ]),
    );
  }
}

// ------------------------------------------------------------------ canvas / background
class CanvasPanel extends StatelessWidget {
  final EditorController c;
  final VoidCallback onPickPhoto;
  const CanvasPanel(this.c, {super.key, required this.onPickPhoto});

  @override
  Widget build(BuildContext context) {
    final d = c.doc;
    return ListView(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), children: [
      Wrap(spacing: 6, children: [
        for (final r in CanvasRatio.values)
          if (r != CanvasRatio.original || d.image != null)
            ChoiceChip(label: Text(r.label), selected: d.ratio == r, onSelected: (_) => c.change(() => d.ratio = r)),
      ]),
      const SizedBox(height: 8),
      if (d.image != null) ...[
        LabeledSlider(
            label: 'بزرگنمایی',
            value: d.imageZoom,
            min: 1,
            max: 3,
            onStart: c.snapshot,
            onChanged: (v) => c.update(() => d.imageZoom = v)),
        LabeledSlider(
            label: 'جابجایی افقی',
            value: d.imageAlign.x,
            onStart: c.snapshot,
            onChanged: (v) => c.update(() => d.imageAlign = Alignment(v, d.imageAlign.y))),
        LabeledSlider(
            label: 'جابجایی عمودی',
            value: d.imageAlign.y,
            onStart: c.snapshot,
            onChanged: (v) => c.update(() => d.imageAlign = Alignment(d.imageAlign.x, v))),
      ],
      Row(children: [
        OutlinedButton.icon(onPressed: onPickPhoto, icon: const Icon(Icons.photo), label: const Text('تغییر عکس')),
        const SizedBox(width: 8),
        if (d.image != null)
          OutlinedButton.icon(
            onPressed: () => c.change(() {
              d.image = null;
              d.subjectCutout = null;
              d.textBehindSubject = false;
              if (d.ratio == CanvasRatio.original) d.ratio = CanvasRatio.story;
            }),
            icon: const Icon(Icons.gradient),
            label: const Text('پس‌زمینه رنگی'),
          ),
      ]),
      const SizedBox(height: 8),
      SizedBox(
        height: 46,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final g in gradientBackgrounds)
            GestureDetector(
              onTap: () => c.change(() {
                d.bgGradient = g;
                d.image = null;
                d.subjectCutout = null;
                d.textBehindSubject = false;
              }),
              child: Container(
                width: 46,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: g)),
              ),
            ),
        ]),
      ),
    ]);
  }
}

// ------------------------------------------------------------------ layers
class LayersPanel extends StatelessWidget {
  final EditorController c;
  const LayersPanel(this.c, {super.key});

  @override
  Widget build(BuildContext context) {
    final layers = c.doc.layers.reversed.toList();
    if (layers.isEmpty) {
      return const Center(child: Text('هنوز لایه‌ای ندارید', style: TextStyle(color: Colors.white54)));
    }
    return ReorderableListView(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      onReorder: (o, n) => c.change(() {
        final list = c.doc.layers.reversed.toList();
        if (n > o) n--;
        final it = list.removeAt(o);
        list.insert(n, it);
        c.doc.layers = list.reversed.toList();
      }),
      children: [
        for (final l in layers)
          ListTile(
            key: ValueKey(l.id),
            dense: true,
            selected: c.selectedId == l.id,
            selectedTileColor: kGold.withValues(alpha: .12),
            leading: Icon(l is TextLayer ? Icons.text_fields : Icons.interests),
            title: Text(
              l is TextLayer ? l.text.replaceAll('\n', ' ') : (iconById((l as IconLayer).iconId)?.name ?? ''),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => c.select(l.id),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                icon: Icon(l.locked ? Icons.lock : Icons.lock_open, size: 18),
                onPressed: () => c.change(() => l.locked = !l.locked),
              ),
              IconButton(
                icon: Icon(l.opacity == 0 ? Icons.visibility_off : Icons.visibility, size: 18),
                onPressed: () => c.change(() => l.opacity = l.opacity == 0 ? 1 : 0),
              ),
            ]),
          ),
      ],
    );
  }
}

// ------------------------------------------------------------------ selected layer quick props
class SelectionPanel extends StatelessWidget {
  final EditorController c;
  final Layer layer;
  final VoidCallback onEditText;
  const SelectionPanel(this.c, this.layer, {super.key, required this.onEditText});

  @override
  Widget build(BuildContext context) {
    final l = layer;
    final suggested = c.analysis?.textColors ?? const <Color>[];
    return ListView(padding: const EdgeInsets.symmetric(vertical: 6), children: [
      SizedBox(
        height: 64,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 6), children: [
          if (l is TextLayer) ToolButton(icon: Icons.edit, label: 'ویرایش', onTap: onEditText),
          ToolButton(icon: Icons.copy, label: 'تکثیر', onTap: c.duplicateSelected),
          ToolButton(icon: Icons.flip_to_front, label: 'جلو', onTap: () => c.bringForward(true)),
          ToolButton(icon: Icons.flip_to_back, label: 'عقب', onTap: () => c.bringForward(false)),
          ToolButton(
              icon: Icons.align_horizontal_center,
              label: 'وسط‌چین',
              onTap: () => c.change(() => l.pos = Offset(.5, l.pos.dy))),
          ToolButton(icon: Icons.rotate_left, label: 'صاف', onTap: () => c.change(() => l.rotation = 0)),
          ToolButton(icon: Icons.delete_outline, label: 'حذف', color: kCoral, onTap: c.removeSelected),
        ]),
      ),
      ColorStrip(
        selected: l is TextLayer ? l.color : (l as IconLayer).color,
        suggested: suggested,
        onPick: (col) => c.change(() {
          if (l is TextLayer) {
            l.color = col;
            l.gradient = null;
          } else if (l is IconLayer) {
            l.color = col;
          }
        }),
      ),
      if (l is IconLayer && (iconById(l.iconId)?.twoTone ?? false)) ...[
        const Padding(padding: EdgeInsets.fromLTRB(16, 6, 16, 0), child: Text('رنگ دوم', style: TextStyle(fontSize: 12))),
        ColorStrip(
          selected: l.color2,
          suggested: [if (c.analysis != null) c.analysis!.accent],
          onPick: (col) => c.change(() => l.color2 = col),
        ),
      ],
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(children: [
          if (l is TextLayer)
            LabeledSlider(
                label: 'اندازه',
                value: l.size,
                min: .02,
                max: .25,
                onStart: c.snapshot,
                onChanged: (v) => c.update(() => l.size = v)),
          if (l is IconLayer) ...[
            LabeledSlider(
                label: 'اندازه',
                value: l.size,
                min: .04,
                max: 1,
                onStart: c.snapshot,
                onChanged: (v) => c.update(() => l.size = v)),
            LabeledSlider(
                label: 'ضخامت خط',
                value: l.stroke,
                min: .5,
                max: 10,
                onStart: c.snapshot,
                onChanged: (v) => c.update(() => l.stroke = v)),
          ],
          LabeledSlider(
              label: 'چرخش',
              value: l.rotation,
              min: -3.1416,
              max: 3.1416,
              onStart: c.snapshot,
              onChanged: (v) => c.update(() => l.rotation = v)),
          LabeledSlider(
              label: 'شفافیت',
              value: l.opacity,
              min: 0,
              max: 1,
              onStart: c.snapshot,
              onChanged: (v) => c.update(() => l.opacity = v)),
        ]),
      ),
    ]);
  }
}
