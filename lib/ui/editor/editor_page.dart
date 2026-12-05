import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/ai/model_manager.dart';
import '../../core/ai/vision.dart';
import '../../core/models.dart';
import '../../data/templates.dart';
import '../tools/eraser_page.dart';
import '../tools/model_download.dart';
import '../widgets/common.dart';
import 'editor_canvas.dart';
import 'editor_controller.dart';
import 'panels.dart';
import 'text_sheet.dart';

enum Tool { none, magic, text, template, icons, filter, adjust, canvas, layers }

enum StartAction { none, eraser, subject, magic }

class EditorPage extends StatefulWidget {
  final Uint8List? image;
  final TemplateDef? template;
  final List<Color>? gradient;
  final StartAction start;
  const EditorPage({super.key, this.image, this.template, this.gradient, this.start = StartAction.none});

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  late final EditorController c = EditorController(EditorDoc(bgGradient: widget.gradient));
  final _repaintKey = GlobalKey();
  Tool tool = Tool.none;
  bool exporting = false;

  @override
  void initState() {
    super.initState();
    c.addListener(() => setState(() {}));
    _init();
  }

  Future<void> _init() async {
    if (widget.template != null) c.applyTemplate(widget.template!);
    if (widget.image != null) {
      await c.setImage(widget.image!);
      if (!mounted) return;
      switch (widget.start) {
        case StartAction.eraser:
          _openEraser();
        case StartAction.subject:
          _subjectTools();
        case StartAction.magic:
          c.magic();
        case StartAction.none:
          break;
      }
    }
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------------ actions
  Future<void> _pickPhoto() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2560, maxHeight: 2560, imageQuality: 96);
    if (x == null) return;
    c.snapshot();
    await c.setImage(await x.readAsBytes());
  }

  void _addText() {
    final t = c.newText('متن خود را بنویسید');
    c.addLayer(t);
    _editText(t);
  }

  Future<void> _editText(TextLayer t) async {
    await showTextSheet(context, c, t);
    if (t.text.trim().isEmpty || t.text == 'متن خود را بنویسید') {
      if (t.text.trim().isEmpty) {
        c.doc.layers.removeWhere((l) => l.id == t.id);
        c.select(null);
      }
    }
    c.update();
  }

  Future<void> _openEraser() async {
    if (c.doc.image == null) {
      toast(context, 'ابتدا یک عکس انتخاب کنید');
      return;
    }
    final out = await Navigator.push<Uint8List>(
      context,
      MaterialPageRoute(builder: (_) => EraserPage(image: c.doc.image!, w: c.doc.imageW, h: c.doc.imageH)),
    );
    if (out != null && out != c.doc.image) {
      c.snapshot();
      await c.setImage(out, analyze: true);
      toast(context, 'شیء حذف شد ✨');
    }
  }

  Future<SubjectMatte?> _matte() async {
    if (c.doc.image == null) {
      toast(context, 'ابتدا یک عکس انتخاب کنید');
      return null;
    }
    if (!await ModelManager.isReady(ModelManager.u2net)) {
      if (!mounted) return null;
      final ok = await downloadModelDialog(context, ModelManager.u2net);
      if (!ok) return null;
    }
    if (!mounted) return null;
    return withProgress(context, 'هوش مصنوعی در حال تشخیص سوژه...', () => Vision.subjectMatte(c.doc.image!));
  }

  Future<void> _subjectTools() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: kSurface,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
            padding: EdgeInsets.all(14),
            child: Text('ابزارهای سوژه (هوش مصنوعی آفلاین)', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          ListTile(
            leading: const Icon(Icons.layers, color: kGold),
            title: const Text('متن پشت سوژه'),
            subtitle: const Text('متن پشت شخص یا شیء اصلی قرار می‌گیرد'),
            onTap: () => Navigator.pop(ctx, 'behind'),
          ),
          ListTile(
            leading: const Icon(Icons.blur_on, color: kGold),
            title: const Text('حالت پرتره'),
            subtitle: const Text('پس‌زمینه محو و سوژه واضح'),
            onTap: () => Navigator.pop(ctx, 'portrait'),
          ),
          ListTile(
            leading: const Icon(Icons.format_color_fill, color: kGold),
            title: const Text('حذف پس‌زمینه با رنگ'),
            subtitle: const Text('پس‌زمینه با یک رنگ دلخواه جایگزین می‌شود'),
            onTap: () => Navigator.pop(ctx, 'color'),
          ),
          if (c.doc.subjectCutout != null)
            ListTile(
              leading: const Icon(Icons.layers_clear),
              title: Text(c.doc.textBehindSubject ? 'خاموش کردن متن پشت سوژه' : 'روشن کردن متن پشت سوژه'),
              onTap: () => Navigator.pop(ctx, 'toggle'),
            ),
        ]),
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'toggle') {
      c.change(() => c.doc.textBehindSubject = !c.doc.textBehindSubject);
      return;
    }
    Color? color;
    if (choice == 'color') {
      color = await pickColor(context, c.analysis?.palette.first ?? Colors.white);
      if (color == null) return;
    }
    try {
      final m = await _matte();
      if (m == null || !mounted) return;
      if (choice == 'behind') {
        final png = await m.cutoutPng();
        c.change(() {
          c.doc.subjectCutout = png;
          c.doc.textBehindSubject = true;
        });
        toast(context, 'متن را جابجا کنید تا پشت سوژه برود ✨');
      } else {
        final out = await withProgress(
          context,
          'در حال ساخت تصویر...',
          () => m.composite(color: color == null ? null : color.toARGB32() & 0xFFFFFF),
        );
        c.snapshot();
        await c.setImage(out);
      }
    } catch (e) {
      if (mounted) toast(context, 'خطا: $e');
    }
  }

  Future<void> _magic() async {
    if (c.analysis == null) {
      if (c.doc.image == null) {
        // no photo: still make it pretty with a template
        c.applyTemplate(templates[DateTime.now().second % templates.length]);
        return;
      }
      toast(context, 'در حال تحلیل عکس، چند لحظه صبر کنید...');
      return;
    }
    if (c.doc.layers.isEmpty) {
      final scene = c.scene;
      final t = c.newText(scene != null && scene.moods.containsKey('child') ? 'یک لحظه‌ی شیرین' : 'زندگی زیباست');
      c.addLayer(t);
    }
    c.magic();
    toast(context, 'رنگ، نور، رنگ متن و جای متن با هوش مصنوعی تنظیم شد ✨');
  }

  // ------------------------------------------------------------------ export
  Future<Uint8List?> _render(double width) async {
    setState(() {
      exporting = true;
      c.selectedId = null;
    });
    await WidgetsBinding.instance.endOfFrame;
    try {
      final ro = _repaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (ro == null) return null;
      final image = await ro.toImage(pixelRatio: width / ro.size.width);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data?.buffer.asUint8List();
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  Future<void> _export() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: kSurface,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(padding: EdgeInsets.all(14), child: Text('خروجی', style: TextStyle(fontWeight: FontWeight.bold))),
          ListTile(
            leading: const Icon(Icons.save_alt, color: kGold),
            title: const Text('ذخیره در گالری (کیفیت بالا ۱۰۸۰)'),
            onTap: () => Navigator.pop(ctx, 'save'),
          ),
          ListTile(
            leading: const Icon(Icons.hd, color: kGold),
            title: const Text('ذخیره با کیفیت خیلی بالا (۲۱۶۰)'),
            onTap: () => Navigator.pop(ctx, 'save4k'),
          ),
          ListTile(
            leading: const Icon(Icons.share, color: kGold),
            title: const Text('اشتراک‌گذاری (اینستاگرام، واتساپ...)'),
            onTap: () => Navigator.pop(ctx, 'share'),
          ),
        ]),
      ),
    );
    if (action == null) return;
    final width = action == 'save4k' ? 2160.0 : 1080.0;
    final bytes = await _render(width);
    if (bytes == null || !mounted) return;
    try {
      if (action == 'share') {
        final dir = await getTemporaryDirectory();
        final f = File('${dir.path}/negareh_${DateTime.now().millisecondsSinceEpoch}.png');
        await f.writeAsBytes(bytes);
        await SharePlus.instance.share(ShareParams(files: [XFile(f.path)]));
      } else {
        if (!await Gal.hasAccess()) await Gal.requestAccess();
        await Gal.putImageBytes(bytes, name: 'negareh_${DateTime.now().millisecondsSinceEpoch}');
        if (mounted) toast(context, 'در گالری ذخیره شد ✅');
      }
    } catch (e) {
      if (mounted) toast(context, 'خطا در ذخیره: $e');
    }
  }

  Future<void> _layerActions(Layer layer) async {
    HapticFeedback.selectionClick();
    c.select(layer.id);
    final action = await showModalBottomSheet<String>(
      context: context, showDragHandle: true, useSafeArea: true,
      builder: (ctx) => ListView(shrinkWrap: true, children: [
        ListTile(title: Text(layer is TextLayer ? layer.text : 'آیکون انتخاب‌شده',
          maxLines: 1, overflow: TextOverflow.ellipsis)),
        for (final item in [
          ('copy', Icons.copy_outlined, 'ساخت کپی'),
          if (!layer.locked) ('center', Icons.center_focus_strong, 'انتقال به مرکز بوم'),
          ('lock', layer.locked ? Icons.lock_open : Icons.lock_outline,
            layer.locked ? 'باز کردن قفل' : 'قفل کردن لایه'),
          if (!layer.locked) ('delete', Icons.delete_outline, 'حذف لایه'),
        ])
          ListTile(leading: Icon(item.$2, color: item.$1 == 'delete' ? kCoral : kGold),
            title: Text(item.$3), onTap: () => Navigator.pop(ctx, item.$1)),
      ]),
    );
    if (!mounted || action == null || c.selected != layer) return;
    switch (action) {
      case 'copy': c.duplicateSelected();
      case 'center': c.change(() => layer.pos = const Offset(.5, .5));
      case 'lock': c.change(() => layer.locked = !layer.locked);
      case 'delete':
        c.removeSelected();
        toast(context, 'لایه حذف شد. برای بازگرداندن، پیکان واگرد را بزنید.');
    }
  }

  Future<void> _photoTools() async {
    final choice = await showModalBottomSheet<String>(
      context: context, showDragHandle: true, useSafeArea: true,
      builder: (ctx) => ListView(shrinkWrap: true, children: [
        for (final item in [
          ('pick', Icons.add_photo_alternate_outlined, c.doc.image == null ? 'انتخاب عکس' : 'تعویض عکس'),
          ('canvas', Icons.crop, 'اندازه و پس‌زمینهٔ بوم'),
          if (c.doc.image != null) ...[
            ('filter', Icons.photo_filter, 'فیلترهای عکس'),
            ('adjust', Icons.tune, 'تنظیم نور و رنگ'),
            ('eraser', Icons.auto_fix_high, 'پاک‌کن هوشمند'),
            ('subject', Icons.person_outline, 'ابزارهای سوژه'),
          ],
        ])
          ListTile(leading: Icon(item.$2, color: kGold), title: Text(item.$3),
            onTap: () => Navigator.pop(ctx, item.$1)),
      ]),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'pick': await _pickPhoto();
      case 'eraser': await _openEraser();
      case 'subject': await _subjectTools();
      default:
        setState(() {
          c.selectedId = null;
          tool = Tool.values.byName(choice);
        });
    }
  }

  // ------------------------------------------------------------------ UI
  @override
  Widget build(BuildContext context) {
    final sel = c.selected;
    return PopScope(
      canPop: c.doc.layers.isEmpty && c.doc.image == null,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('خروج از ویرایشگر؟'),
            content: const Text('تغییرات ذخیره نشده از بین می‌رود.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ماندن')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('خروج')),
            ],
          ),
        );
        if (leave == true && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: kBg,
        appBar: AppBar(
          backgroundColor: kBg,
          title: const Text('ویرایشگر', maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(tooltip: 'جادوی عکس', onPressed: _magic, icon: const Icon(Icons.auto_awesome, color: kGold)),
            IconButton(tooltip: 'واگرد', onPressed: c.canUndo ? c.undo : null, icon: const Icon(Icons.undo)),
            IconButton(tooltip: 'انجام دوباره', onPressed: c.canRedo ? c.redo : null, icon: const Icon(Icons.redo)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FilledButton.icon(
                onPressed: exporting ? null : _export,
                icon: const Icon(Icons.ios_share, size: 18),
                label: const Text('خروجی'),
              ),
            ),
          ],
        ),
        body: Column(children: [
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Container(
                  decoration: BoxDecoration(boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: .5), blurRadius: 24, spreadRadius: 2),
                  ]),
                  child: EditorCanvas(
                    c: c,
                    repaintKey: _repaintKey,
                    exporting: exporting,
                    onEditText: _editText,
                    onLayerActions: _layerActions,
                  ),
                ),
              ),
            ),
          ),
          if (c.busy) const LinearProgressIndicator(),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            child: Container(
              color: kSurface,
              height: _panelHeight(sel).clamp(0.0, MediaQuery.sizeOf(context).height * .32).toDouble(),
              child: _panel(sel),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(color: kSurface,
              border: Border(top: BorderSide(color: kGold.withValues(alpha: .25)))),
            child: SafeArea(top: false, child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Expanded(child: ToolButton(icon: Icons.title, label: 'متن', onTap: _addText)),
                Expanded(child: _t(Tool.template, Icons.dashboard_customize_outlined, 'قالب')),
                Expanded(child: ToolButton(icon: Icons.image_outlined, label: 'عکس', onTap: _photoTools,
                  active: sel == null && [Tool.canvas, Tool.filter, Tool.adjust].contains(tool))),
                Expanded(child: _t(Tool.icons, Icons.interests_outlined, 'آیکون')),
                Expanded(child: _t(Tool.layers, Icons.layers_outlined, 'لایه‌ها')),
              ]),
            )),
          ),
        ]),
      ),
    );
  }

  Widget _t(Tool t, IconData icon, String label) => ToolButton(
        icon: icon,
        label: label,
        active: tool == t && c.selected == null,
        onTap: () => setState(() {
          c.selectedId = null;
          tool = tool == t ? Tool.none : t;
        }),
      );

  double _panelHeight(Layer? sel) {
    if (sel != null) return 230;
    switch (tool) {
      case Tool.none:
      case Tool.magic:
      case Tool.text:
        return 0;
      case Tool.template:
        return 136;
      case Tool.filter:
        return c.doc.adj.preset != null ? 160 : 120;
      case Tool.icons:
      case Tool.adjust:
      case Tool.canvas:
      case Tool.layers:
        return 250;
    }
  }

  Widget _panel(Layer? sel) {
    if (sel != null) {
      return SelectionPanel(c, sel, onEditText: () {
        if (sel is TextLayer) _editText(sel);
      });
    }
    switch (tool) {
      case Tool.template:
        return TemplatesPanel(c);
      case Tool.icons:
        return IconsPanel(c);
      case Tool.filter:
        return SingleChildScrollView(child: FilterPanel(c));
      case Tool.adjust:
        return AdjustPanel(c);
      case Tool.canvas:
        return CanvasPanel(c, onPickPhoto: _pickPhoto);
      case Tool.layers:
        return LayersPanel(c);
      default:
        return const SizedBox();
    }
  }
}
