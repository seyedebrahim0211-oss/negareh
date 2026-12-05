import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;

import '../../core/ai/cloud_ai.dart';
import '../../core/ai/labeler.dart';
import '../../core/fonts.dart';
import '../../core/models.dart';
import '../../core/persian_text.dart';
import '../../data/poems.dart';
import '../../data/presets.dart';
import '../render/layer_views.dart';
import '../widgets/common.dart';
import 'editor_controller.dart';

Future<void> showTextSheet(BuildContext context, EditorController c, TextLayer layer) {
  c.snapshot();
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: kSurface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * .62,
        child: TextSheet(c: c, layer: layer),
      ),
    ),
  );
}

enum PaintMode { all, letters, dots }

class TextSheet extends StatefulWidget {
  final EditorController c;
  final TextLayer layer;
  const TextSheet({super.key, required this.c, required this.layer});
  @override
  State<TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<TextSheet> with SingleTickerProviderStateMixin {
  late final TextEditingController _tc = TextEditingController(text: widget.layer.text);
  late final TabController _tabs = TabController(length: 4, vsync: this);
  PaintMode mode = PaintMode.all;
  Color brush = const Color(0xFFD7263D);
  String fontCat = 'همه';
  final _paraKey = GlobalKey();

  TextLayer get l => widget.layer;
  List<Color> get suggested => widget.c.analysis?.textColors ?? const [];

  void _set(VoidCallback fn) {
    fn();
    widget.c.update();
    setState(() {});
  }

  @override
  void dispose() {
    _tc.dispose();
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      const SizedBox(height: 8),
      Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
      TabBar(
        controller: _tabs,
        labelColor: kGold,
        indicatorColor: kGold,
        unselectedLabelColor: Colors.white60,
        tabs: const [Tab(text: 'متن'), Tab(text: 'فونت'), Tab(text: 'رنگ'), Tab(text: 'افکت')],
      ),
      Expanded(
        child: TabBarView(controller: _tabs, children: [
          _textTab(),
          _fontTab(),
          _colorTab(),
          _effectTab(),
        ]),
      ),
    ]);
  }

  // ------------------------------------------------------------------ text
  Widget _textTab() {
    return ListView(padding: const EdgeInsets.all(14), children: [
      TextField(
        controller: _tc,
        autofocus: l.text.isEmpty || l.text == 'متن خود را بنویسید',
        maxLines: 5,
        minLines: 2,
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.center,
        style: TextStyle(fontFamily: l.font, fontSize: 20),
        decoration: InputDecoration(
          filled: true,
          fillColor: kSurface2,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          hintText: 'متن خود را بنویسید...',
        ),
        onChanged: (v) => _set(() => l.setText(v)),
      ),
      Wrap(spacing: 8, children: [
        ActionChip(label: const Text('اصلاح نگارش فارسی'), onPressed: () {
          final value = normalizePersian(_tc.text);
          _tc.text = value;
          _set(() => l.setText(value));
        }),
        if (widget.c.scene?.topMoods.isNotEmpty ?? false)
          ActionChip(label: const Text('هشتگ از روی عکس'), onPressed: () {
            final tags = sceneHashtags(widget.c.scene!.topMoods)
                .where((tag) => !_tc.text.split(RegExp(r'\s+')).contains(tag)).join(' ');
            if (tags.isEmpty) return;
            final value = [_tc.text.trimRight(), tags].where((s) => s.isNotEmpty).join('\n');
            _tc.text = value;
            _set(() => l.setText(value));
          }),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
          child: FilledButton.tonalIcon(
            icon: const Icon(Icons.auto_awesome),
            label: const Text('پیشنهاد متن هوشمند'),
            onPressed: _suggest,
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filledTonal(
          tooltip: 'کشیده (ـ)',
          icon: const Text('ـــ', style: TextStyle(fontWeight: FontWeight.bold)),
          onPressed: () => _insert('ـ'),
        ),
        IconButton.filledTonal(
          tooltip: 'نیم‌فاصله',
          icon: const Icon(Icons.space_bar),
          onPressed: () => _insert('‌'),
        ),
      ]),
      const SizedBox(height: 8),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final h in ['َ', 'ُ', 'ِ', 'ّ', 'ً', 'ْ', '«', '»', '؛', '،', '❤', '✨'])
          ActionChip(label: Text(h, style: const TextStyle(fontSize: 18)), onPressed: () => _insert(h)),
      ]),
      const SizedBox(height: 8),
      SegmentedButton<TextAlign>(
        segments: const [
          ButtonSegment(value: TextAlign.right, icon: Icon(Icons.format_align_right)),
          ButtonSegment(value: TextAlign.center, icon: Icon(Icons.format_align_center)),
          ButtonSegment(value: TextAlign.left, icon: Icon(Icons.format_align_left)),
          ButtonSegment(value: TextAlign.justify, icon: Icon(Icons.format_align_justify)),
        ],
        selected: {l.align},
        onSelectionChanged: (s) => _set(() => l.align = s.first),
      ),
    ]);
  }

  void _insert(String s) {
    final sel = _tc.selection;
    final t = _tc.text;
    final start = sel.isValid ? sel.start : t.length;
    final end = sel.isValid ? sel.end : t.length;
    final nt = t.replaceRange(start, end, s);
    _tc.value = TextEditingValue(text: nt, selection: TextSelection.collapsed(offset: start + s.length));
    _set(() => l.setText(nt));
  }

  Future<void> _suggest() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kSurface,
      builder: (_) => SizedBox(
        height: MediaQuery.of(context).size.height * .7,
        child: CaptionPicker(scene: widget.c.scene),
      ),
    );
    if (picked != null) {
      _tc.text = picked;
      _set(() => l.setText(picked));
    }
  }

  // ------------------------------------------------------------------ fonts
  Widget _fontTab() {
    final list = FontRegistry.byCategory(fontCat);
    return Column(children: [
      SizedBox(
        height: 48,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(6), children: [
          for (final cat in FontRegistry.categories)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: ChoiceChip(
                label: Text(cat),
                selected: fontCat == cat,
                onSelected: (_) => setState(() => fontCat = cat),
              ),
            ),
        ]),
      ),
      Expanded(
        child: GridView.builder(
          padding: const EdgeInsets.all(10),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, childAspectRatio: 2.4, mainAxisSpacing: 8, crossAxisSpacing: 8),
          itemCount: list.length + 1,
          itemBuilder: (_, i) {
            if (i == list.length) {
              return OutlinedButton.icon(
                icon: const Icon(Icons.upload_file),
                label: const Text('افزودن فونت (TTF)'),
                onPressed: _importFont,
              );
            }
            final f = list[i];
            final sel = f.family == l.font;
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _set(() => l.font = f.family),
              child: Container(
                decoration: BoxDecoration(
                  color: sel ? kGold.withValues(alpha: .2) : kSurface2,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: sel ? kGold : Colors.transparent),
                ),
                alignment: Alignment.center,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(
                    l.text.trim().isEmpty ? 'نگاره' : l.text.split('\n').first,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontFamily: f.family, fontSize: 20),
                  ),
                  Text(f.label, style: const TextStyle(fontSize: 10, color: Colors.white54)),
                ]),
              ),
            );
          },
        ),
      ),
      SwitchListTile(
        dense: true,
        title: const Text('ضخیم (Bold)'),
        value: l.bold,
        onChanged: (v) => _set(() => l.bold = v),
      ),
    ]);
  }

  Future<void> _importFont() async {
    final r = await FilePicker.pickFiles(type: FileType.any);
    final path = (r == null || r.isEmpty) ? null : r.first.path;
    if (path == null) return;
    if (!path.toLowerCase().endsWith('.ttf') && !path.toLowerCase().endsWith('.otf')) {
      if (mounted) toast(context, 'فقط فایل TTF یا OTF');
      return;
    }
    final info = await FontRegistry.importFont(path);
    if (info != null) {
      _set(() => l.font = info.family);
      setState(() => fontCat = 'من');
    }
  }

  // ------------------------------------------------------------------ colour
  Widget _colorTab() {
    return ListView(padding: const EdgeInsets.symmetric(vertical: 10), children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: SegmentedButton<PaintMode>(
          segments: const [
            ButtonSegment(value: PaintMode.all, label: Text('همه متن')),
            ButtonSegment(value: PaintMode.letters, label: Text('حرف به حرف')),
            ButtonSegment(value: PaintMode.dots, label: Text('نقطه‌ها')),
          ],
          selected: {mode},
          onSelectionChanged: (s) => setState(() => mode = s.first),
        ),
      ),
      const SizedBox(height: 10),
      if (mode == PaintMode.all) ...[
        ColorStrip(
          selected: l.color,
          suggested: suggested,
          onPick: (c) => _set(() {
            l.color = c;
            l.gradient = null;
          }),
        ),
        const _Hint('رنگ‌های ✨ با هوش مصنوعی از خود عکس استخراج شده‌اند'),
        const Padding(padding: EdgeInsets.fromLTRB(16, 12, 16, 4), child: Text('گرادیان')),
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: [
            _gradChip(null),
            for (final g in textGradients) _gradChip(g),
          ]),
        ),
      ],
      if (mode == PaintMode.letters) ...[
        const _Hint('رنگ را انتخاب کنید و روی هر حرف ضربه بزنید'),
        ColorStrip(selected: brush, suggested: suggested, onPick: (c) => setState(() => brush = c)),
        _letterPainter(),
        Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
          ActionChip(
            avatar: const Icon(Icons.format_color_fill, size: 18),
            label: const Text('رنگ بخش انتخاب‌شده'),
            onPressed: () {
              final s = _tc.selection;
              if (!s.isValid || s.isCollapsed) {
                toast(context, 'در تب «متن» بخشی از متن را انتخاب کنید');
                return;
              }
              _set(() {
                l.fixCharColors();
                for (var i = s.start; i < s.end && i < l.charColors.length; i++) {
                  l.charColors[i] = brush;
                }
              });
            },
          ),
          ActionChip(
            avatar: const Icon(Icons.auto_awesome, size: 18),
            label: const Text('رنگین‌کمان هوشمند'),
            onPressed: () => _set(() {
              final pal = suggested.isNotEmpty ? suggested : swatches.skip(2).take(6).toList();
              l.fixCharColors();
              var k = 0;
              for (var i = 0; i < l.text.length; i++) {
                if (l.text[i].trim().isEmpty) continue;
                l.charColors[i] = pal[k++ % pal.length];
              }
            }),
          ),
          ActionChip(
            avatar: const Icon(Icons.text_fields, size: 18),
            label: const Text('کلمه به کلمه'),
            onPressed: () => _set(() {
              l.fixCharColors();
              var word = 0;
              for (var i = 0; i < l.text.length; i++) {
                if (l.text[i] == ' ' || l.text[i] == '\n') {
                  word++;
                  continue;
                }
                l.charColors[i] = word.isEven ? l.color : brush;
              }
            }),
          ),
          ActionChip(
            avatar: const Icon(Icons.restart_alt, size: 18),
            label: const Text('حذف رنگ حروف'),
            onPressed: () => _set(() => l.charColors = List<Color?>.filled(l.text.length, null, growable: true)),
          ),
        ]),
      ],
      if (mode == PaintMode.dots) ...[
        const _Hint('نقطه‌های حروف (مثل ب، ت، ن، ی) رنگ جداگانه می‌گیرند'),
        ColorStrip(
          selected: l.dotColor,
          suggested: [if (widget.c.analysis != null) widget.c.analysis!.accent, ...suggested],
          allowNone: true,
          onNone: () => _set(() => l.dotColor = null),
          onPick: (c) => _set(() => l.dotColor = c),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(14)),
            child: Center(child: TextLayerView(l.copy()..size = .1, 300)),
          ),
        ),
      ],
    ]);
  }

  Widget _gradChip(List<Color>? g) {
    final sel = g == null ? l.gradient == null : (l.gradient != null && l.gradient!.first == g.first && l.gradient!.last == g.last);
    return GestureDetector(
      onTap: () => _set(() => l.gradient = g == null ? null : List<Color>.from(g)),
      child: Container(
        width: 56,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: g == null ? null : LinearGradient(colors: g),
          border: Border.all(color: sel ? kGold : Colors.white24, width: sel ? 3 : 1),
        ),
        child: g == null ? const Icon(Icons.block, size: 18, color: Colors.white54) : null,
      ),
    );
  }

  Widget _letterPainter() {
    final base = baseTextStyle(l, 300).copyWith(fontSize: 34, height: 1.6, letterSpacing: 0);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(14)),
        child: GestureDetector(
          onTapDown: (d) {
            final ro = _paraKey.currentContext?.findRenderObject();
            if (ro is! RenderParagraph) return;
            final local = ro.globalToLocal(d.globalPosition);
            final pos = ro.getPositionForOffset(local);
            var i = pos.offset;
            // pick the glyph under the finger (RTL: affinity tells the side)
            if (pos.affinity == TextAffinity.upstream && i > 0) i--;
            if (i >= l.text.length) i = l.text.length - 1;
            if (i < 0) return;
            _set(() {
              l.fixCharColors();
              l.charColors[i] = brush;
            });
          },
          child: Center(
            child: RichText(
              key: _paraKey,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              text: coloredSpan(l, l.text, base),
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ effects
  Widget _effectTab() {
    void s() => widget.c.snapshot();
    return ListView(padding: const EdgeInsets.all(10), children: [
      LabeledSlider(label: 'اندازه', value: l.size, min: .02, max: .25, onStart: s, onChanged: (v) => _set(() => l.size = v)),
      LabeledSlider(label: 'فاصله خطوط', value: l.lineHeight, min: .8, max: 3, onStart: s, onChanged: (v) => _set(() => l.lineHeight = v)),
      LabeledSlider(label: 'فاصله حروف', value: l.letterSpacing, min: -.1, max: .5, onStart: s, onChanged: (v) => _set(() => l.letterSpacing = v)),
      LabeledSlider(label: 'عرض کادر', value: l.maxWidth, min: .3, max: 1.2, onStart: s, onChanged: (v) => _set(() => l.maxWidth = v)),
      LabeledSlider(label: 'شفافیت', value: l.opacity, min: 0, max: 1, onStart: s, onChanged: (v) => _set(() => l.opacity = v)),
      const Divider(),
      LabeledSlider(label: 'دورخط', value: l.strokeWidth, min: 0, max: .25, onStart: s, onChanged: (v) => _set(() => l.strokeWidth = v)),
      ColorStrip(selected: l.strokeColor, suggested: suggested, onPick: (c) => _set(() => l.strokeColor = c)),
      const Divider(),
      LabeledSlider(label: 'سایه', value: l.shadowBlur, min: 0, max: .6, onStart: s, onChanged: (v) => _set(() => l.shadowBlur = v)),
      ColorStrip(
          selected: l.shadowColor,
          onPick: (c) => _set(() {
                l.shadowColor = c;
                if (l.shadowBlur == 0) l.shadowBlur = .15;
              })),
      const Divider(),
      const Padding(padding: EdgeInsets.all(6), child: Text('کادر پشت متن')),
      ColorStrip(
        selected: l.boxColor,
        allowNone: true,
        onNone: () => _set(() => l.boxColor = null),
        suggested: [for (final c in suggested) c.withValues(alpha: .75)],
        onPick: (c) => _set(() => l.boxColor = c),
      ),
    ]);
  }
}

class _Hint extends StatelessWidget {
  final String text;
  const _Hint(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Text(text, style: const TextStyle(fontSize: 12, color: Colors.white54)),
      );
}

/// Offline poem/caption bank filtered by the detected scene, plus optional
/// online generation.
class CaptionPicker extends StatefulWidget {
  final SceneInfo? scene;
  const CaptionPicker({super.key, this.scene});
  @override
  State<CaptionPicker> createState() => _CaptionPickerState();
}

class _CaptionPickerState extends State<CaptionPicker> {
  String? mood;
  List<String>? aiResults;
  bool loading = false;
  final topic = TextEditingController();

  @override
  void dispose() {
    topic.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    if (!await CloudAi.configured) {
      if (mounted) toast(context, 'ابتدا در تنظیمات، سرویس هوش مصنوعی آنلاین را تنظیم کنید');
      return;
    }
    setState(() => loading = true);
    try {
      final r = await CloudAi.captions(
        topic: topic.text.trim().isEmpty ? (moods[mood] ?? 'زندگی') : topic.text.trim(),
        sceneLabels: widget.scene?.labels ?? const [],
      );
      setState(() => aiResults = r);
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = SceneLabeler.suggest(widget.scene, mood: mood);
    final detected = widget.scene?.topMoods.map((m) => moods[m] ?? m).take(3).join('، ') ?? '';
    return Column(children: [
      const SizedBox(height: 10),
      const Text('پیشنهاد متن', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      if (detected.isNotEmpty)
        Padding(
          padding: const EdgeInsets.all(4),
          child: Text('✨ هوش مصنوعی در عکس دید: $detected', style: const TextStyle(fontSize: 12, color: kGold)),
        ),
      SizedBox(
        height: 46,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(6), children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: ChoiceChip(label: const Text('پیشنهادی'), selected: mood == null, onSelected: (_) => setState(() => mood = null)),
          ),
          for (final m in moods.entries)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: ChoiceChip(label: Text(m.value), selected: mood == m.key, onSelected: (_) => setState(() => mood = m.key)),
            ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: topic,
              decoration: const InputDecoration(hintText: 'موضوع برای هوش مصنوعی آنلاین (اختیاری)', isDense: true),
            ),
          ),
          const SizedBox(width: 8),
          loading
              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
              : IconButton.filled(onPressed: _generate, icon: const Icon(Icons.auto_awesome)),
        ]),
      ),
      Expanded(
        child: ListView(padding: const EdgeInsets.all(10), children: [
          if (aiResults != null)
            for (final t in aiResults!) _card(t, 'هوش مصنوعی', ai: true),
          for (final c in list) _card(c.text, c.source),
        ]),
      ),
    ]);
  }

  Widget _card(String text, String? source, {bool ai = false}) => Card(
        color: ai ? kGold.withValues(alpha: .15) : kSurface2,
        child: ListTile(
          title: Text(text, textAlign: TextAlign.center, style: const TextStyle(height: 1.7)),
          subtitle: source == null ? null : Text(source, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)),
          onTap: () => Navigator.pop(context, text),
        ),
      );
}
