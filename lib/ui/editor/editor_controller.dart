import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/ai/analyzer.dart';
import '../../core/ai/labeler.dart';
import '../../core/fonts.dart';
import '../../core/models.dart';
import '../../data/templates.dart';

class EditorController extends ChangeNotifier {
  EditorDoc doc;
  String? selectedId;
  PhotoAnalysis? analysis;
  SceneInfo? scene;
  bool busy = false;
  String? busyText;
  final List<EditorDoc> _undo = [];
  final List<EditorDoc> _redo = [];

  EditorController(this.doc);

  Layer? get selected {
    for (final l in doc.layers) {
      if (l.id == selectedId) return l;
    }
    return null;
  }

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  /// Call before a change to make it undoable.
  void snapshot() {
    _undo.add(doc.copy());
    if (_undo.length > 40) _undo.removeAt(0);
    _redo.clear();
  }

  void update([VoidCallback? fn]) {
    fn?.call();
    notifyListeners();
  }

  void change(VoidCallback fn) {
    snapshot();
    fn();
    notifyListeners();
  }

  void undo() {
    if (_undo.isEmpty) return;
    _redo.add(doc.copy());
    doc = _undo.removeLast();
    if (selected == null) selectedId = null;
    notifyListeners();
  }

  void redo() {
    if (_redo.isEmpty) return;
    _undo.add(doc.copy());
    doc = _redo.removeLast();
    notifyListeners();
  }

  void select(String? id) {
    selectedId = id;
    notifyListeners();
  }

  void setBusy(String? text) {
    busy = text != null;
    busyText = text;
    notifyListeners();
  }

  Future<void> setImage(Uint8List bytes, {bool analyze = true, bool keepCutout = false}) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    try {
      final metadata = await ui.ImageDescriptor.encoded(buffer);
      try {
        doc.image = bytes;
        doc.imageW = metadata.width;
        doc.imageH = metadata.height;
      } finally {
        metadata.dispose();
      }
    } finally {
      buffer.dispose();
    }
    if (!keepCutout) {
      doc.subjectCutout = null;
      doc.textBehindSubject = false;
    }
    notifyListeners();
    if (analyze) {
      analysis = await Analyzer.analyze(bytes);
      notifyListeners();
      scene = await SceneLabeler.label(bytes);
      notifyListeners();
    }
  }

  void addLayer(Layer l) {
    change(() => doc.layers.add(l));
    selectedId = l.id;
    notifyListeners();
  }

  void removeSelected() {
    final id = selectedId;
    if (id == null) return;
    change(() => doc.layers.removeWhere((l) => l.id == id));
    selectedId = null;
    notifyListeners();
  }

  void duplicateSelected() {
    final s = selected;
    if (s == null) return;
    final c = s.copy(newIdentity: true)..pos = s.pos + const Offset(.04, .04);
    addLayer(c);
  }

  void bringForward(bool front) {
    final s = selected;
    if (s == null) return;
    change(() {
      doc.layers.remove(s);
      if (front) {
        doc.layers.add(s);
      } else {
        doc.layers.insert(0, s);
      }
    });
  }

  void applyTemplate(TemplateDef t) {
    change(() {
      doc.layers = t.build();
      if (t.preset != null && doc.image != null) {
        doc.adj.preset = t.preset;
        doc.adj.presetStrength = .7;
      }
      if (doc.image == null) doc.bgGradient = List<Color>.from(t.preview);
    });
    selectedId = null;
    notifyListeners();
  }

  TextLayer newText(String text) {
    final a = analysis;
    return TextLayer(
      text: text,
      font: FontRegistry.defaultTitleFont,
      color: a != null ? a.textColors.first : Colors.white,
      size: text.length > 40 ? .05 : .085,
      pos: Offset(.5, a?.bestY ?? .3),
      shadowBlur: a != null && a.bestRegionLuma < .5 ? .12 : 0,
    );
  }

  /// One-tap "AI magic": auto-enhance + harmonious text colours + smart text
  /// placement in the calmest region + readability fixes.
  void magic() {
    final a = analysis;
    if (a == null) return;
    change(() {
      doc.adj
        ..exposure = a.exposure
        ..contrast = a.contrast
        ..saturation = a.saturation
        ..warmth = a.warmth
        ..preset = a.suggestedPreset
        ..presetStrength = .45;
      final texts = doc.layers.whereType<TextLayer>().toList();
      final all = doc.layers;
      if (all.isNotEmpty) {
        // move the whole composition so its centre sits in the calm band
        var minY = 1.0, maxY = 0.0;
        for (final l in all) {
          if (l.pos.dy < minY) minY = l.pos.dy;
          if (l.pos.dy > maxY) maxY = l.pos.dy;
        }
        final shift = a.bestY - (minY + maxY) / 2;
        final lo = -minY + .06, hi = .94 - maxY;
        final lim = lo > hi ? 0.0 : shift.clamp(lo, hi);
        for (final l in all) {
          l.pos = Offset(l.pos.dx, l.pos.dy + lim);
        }
      }
      for (var i = 0; i < texts.length; i++) {
        final t = texts[i];
        t.color = a.textColors[i == 0 ? 0 : (i % a.textColors.length)];
        t.charColors = List<Color?>.filled(t.text.length, null, growable: true);
        final bg = a.bestRegionLuma > .5 ? Colors.white : Colors.black;
        if (Analyzer.contrastRatio(t.color, bg) < 3 && t.shadowBlur == 0) {
          t.shadowBlur = .12;
        }
      }
      for (final ic in doc.layers.whereType<IconLayer>()) {
        ic.color = a.textColors.first;
        ic.color2 = a.accent;
      }
    });
  }
}
