import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/poems.dart';

class SceneInfo {
  final List<String> labels;
  final Map<String, double> moods; // mood -> score
  SceneInfo(this.labels, this.moods);

  List<String> get topMoods {
    final e = moods.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return e.map((x) => x.key).toList();
  }
}

/// On-device scene understanding (Google ML Kit, bundled model — offline).
class SceneLabeler {
  static ImageLabeler? _labeler;

  static Future<SceneInfo> label(Uint8List bytes) async {
    try {
      _labeler ??= ImageLabeler(options: ImageLabelerOptions(confidenceThreshold: .45));
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/scene_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await f.writeAsBytes(bytes);
      final labels = await _labeler!.processImage(InputImage.fromFilePath(f.path));
      f.delete().ignore();
      final moods = <String, double>{};
      final names = <String>[];
      for (final l in labels) {
        names.add(l.label);
        final key = l.label.toLowerCase();
        for (final e in labelMoods.entries) {
          if (key.contains(e.key)) {
            moods[e.value] = (moods[e.value] ?? 0) + l.confidence;
          }
        }
      }
      return SceneInfo(names, moods);
    } catch (_) {
      return SceneInfo(const [], const {});
    }
  }

  static List<Caption> suggest(SceneInfo? scene, {String? mood}) {
    if (mood != null) return captions.where((c) => c.tags.contains(mood)).toList();
    if (scene == null || scene.moods.isEmpty) return captions;
    final order = scene.topMoods;
    final scored = [...captions]..sort((a, b) {
        int rank(Caption c) {
          var best = 99;
          for (final t in c.tags) {
            final i = order.indexOf(t);
            if (i >= 0 && i < best) best = i;
          }
          return best;
        }

        return rank(a).compareTo(rank(b));
      });
    return scored;
  }
}
