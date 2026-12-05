import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

class FontInfo {
  final String family;
  final String label;
  final String category;
  final bool user;
  const FontInfo(this.family, this.label, this.category, {this.user = false});
}

/// Discovers fonts bundled in assets/fonts (fetched at build time) and fonts
/// the user imported, and registers them with the engine at runtime.
class FontRegistry {
  static final List<FontInfo> fonts = [];
  static const String uiFont = 'Vazirmatn';
  static bool _hasUiFont = false;
  static String? get uiFamily => _hasUiFont ? uiFont : null;

  static const List<String> categories = [
    'همه', 'دست‌نویس', 'خوشنویسی', 'تیتر', 'ساده', 'نسخ', 'تزئینی', 'من',
  ];

  static String familyOf(String file) {
    var name = file.split('/').last;
    name = name.replaceAll(RegExp(r'\.(ttf|otf)$', caseSensitive: false), '');
    final i = name.indexOf('-');
    return i > 0 ? name.substring(0, i) : name;
  }

  static Future<void> init() async {
    fonts.clear();
    Map<String, dynamic> meta = {};
    try {
      meta = jsonDecode(await rootBundle.loadString('assets/fonts/fonts.json'))
          as Map<String, dynamic>;
    } catch (_) {}

    final grouped = <String, List<String>>{};
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      for (final a in manifest.listAssets()) {
        if (!a.startsWith('assets/fonts/')) continue;
        final l = a.toLowerCase();
        if (!l.endsWith('.ttf') && !l.endsWith('.otf')) continue;
        grouped.putIfAbsent(familyOf(a), () => []).add(a);
      }
    } catch (_) {}

    final deferred = <Future<void> Function()>[];
    for (final entry in grouped.entries) {
      Future<void> load() async {
      final loader = FontLoader(entry.key);
      for (final a in entry.value) {
        loader.addFont(rootBundle.load(a));
      }
      await loader.load();
      }
      if (entry.key == uiFont) {
        await load();
      } else {
        deferred.add(load);
      }
      final m = meta[entry.key] as Map<String, dynamic>?;
      fonts.add(FontInfo(
        entry.key,
        (m?['label'] as String?) ?? entry.key,
        (m?['cat'] as String?) ?? 'ساده',
      ));
      if (entry.key == uiFont) _hasUiFont = true;
    }


    // keep the order of fonts.json (curated), unknown ones at the end
    final order = meta.keys.toList();
    fonts.sort((a, b) {
      final ia = order.indexOf(a.family), ib = order.indexOf(b.family);
      return (ia < 0 ? 999 : ia).compareTo(ib < 0 ? 999 : ib);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      for (final load in deferred) {
        try { await load(); } catch (_) {}
      }
      await _loadUserFonts();
    });
  }

  static Future<Directory> _userDir() async {
    final d = Directory('${(await getApplicationSupportDirectory()).path}/fonts');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  static Future<void> _loadUserFonts() async {
    try {
      final dir = await _userDir();
      for (final f in dir.listSync().whereType<File>()) {
        await _registerFile(f);
      }
    } catch (_) {}
  }

  static Future<FontInfo?> _registerFile(File f) async {
    final family = 'user_${familyOf(f.path)}';
    final loader = FontLoader(family)
      ..addFont(f.readAsBytes().then((b) => ByteData.sublistView(b)));
    await loader.load();
    final info = FontInfo(family, familyOf(f.path), 'من', user: true);
    fonts.removeWhere((x) => x.family == family);
    fonts.add(info);
    return info;
  }

  /// Copies a user-picked TTF/OTF into app storage and registers it.
  static Future<FontInfo?> importFont(String path) async {
    final dir = await _userDir();
    final dest = File('${dir.path}/${path.split(Platform.pathSeparator).last}');
    await File(path).copy(dest.path);
    return _registerFile(dest);
  }

  static List<FontInfo> byCategory(String cat) {
    if (cat == 'همه') return fonts;
    return fonts.where((f) => f.category == cat).toList();
  }

  static String get defaultTitleFont {
    for (final f in ['ArefRuqaa', 'Lalezar', 'Vazirmatn']) {
      if (fonts.any((x) => x.family == f)) return f;
    }
    return fonts.isNotEmpty ? fonts.first.family : 'sans-serif';
  }

  static String pick(List<String> preferred) {
    for (final f in preferred) {
      if (fonts.any((x) => x.family == f)) return f;
    }
    return defaultTitleFont;
  }
}
