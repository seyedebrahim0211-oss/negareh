import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../config.dart';

class ModelInfo {
  final String id;
  final String title;
  final String description;
  final String file;
  final int approxMb;
  final List<String> urls;
  final String? bundledAsset;
  const ModelInfo(this.id, this.title, this.description, this.file, this.approxMb, this.urls,
      {this.bundledAsset});
}

/// On-device AI models. They are downloaded once (or shipped in the APK) and
/// then run completely offline with ONNX Runtime.
class ModelManager {
  static final lama = ModelInfo(
    'lama',
    'حذف شیء (LaMa)',
    'مدل قدرتمند ترمیم تصویر برای پاک کردن اشیا و افراد از عکس',
    'lama_fp32.onnx',
    208,
    [
      '${AppConfig.releasesBase}/download/models/lama_fp32.onnx',
      'https://huggingface.co/Carve/LaMa-ONNX/resolve/main/lama_fp32.onnx',
    ],
  );

  static final u2net = ModelInfo(
    'u2netp',
    'تشخیص سوژه (U²-Net)',
    'جداسازی سوژه از پس‌زمینه، متن پشت سوژه و پرتره',
    'u2netp.onnx',
    5,
    [
      '${AppConfig.releasesBase}/download/models/u2netp.onnx',
      'https://github.com/danielgatis/rembg/releases/download/v0.0.0/u2netp.onnx',
    ],
    bundledAsset: 'assets/models/u2netp.onnx',
  );

  static List<ModelInfo> get all => [u2net, lama];

  static Future<File> fileOf(ModelInfo m) async {
    final dir = Directory('${(await getApplicationSupportDirectory()).path}/models');
    if (!await dir.exists()) await dir.create(recursive: true);
    return File('${dir.path}/${m.file}');
  }

  static Future<bool> isReady(ModelInfo m) async {
    final f = await fileOf(m);
    if (await f.exists() && await f.length() > 1024 * 1024) return true;
    if (m.bundledAsset != null) {
      try {
        final data = await rootBundle.load(m.bundledAsset!);
        await f.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
        return true;
      } catch (_) {}
    }
    return false;
  }

  static Future<void> delete(ModelInfo m) async {
    final f = await fileOf(m);
    if (await f.exists()) await f.delete();
  }

  /// Downloads the model, reporting progress 0..1. Tries mirrors in order.
  static Future<File> download(ModelInfo m, void Function(double p) onProgress) async {
    final dest = await fileOf(m);
    final tmp = File('${dest.path}.part');
    Object? lastError;
    for (final url in m.urls) {
      final client = http.Client();
      try {
        final res = await client.send(http.Request('GET', Uri.parse(url)));
        if (res.statusCode != 200) {
          lastError = 'HTTP ${res.statusCode}';
          continue;
        }
        final total = res.contentLength ?? m.approxMb * 1024 * 1024;
        var got = 0;
        final sink = tmp.openWrite();
        await for (final chunk in res.stream) {
          sink.add(chunk);
          got += chunk.length;
          onProgress((got / total).clamp(0, 1));
        }
        await sink.close();
        if (await tmp.length() < 1024 * 1024) {
          lastError = 'فایل ناقص است';
          continue;
        }
        if (await dest.exists()) await dest.delete();
        await tmp.rename(dest.path);
        return dest;
      } catch (e) {
        lastError = e;
      } finally {
        client.close();
      }
    }
    throw Exception('دانلود مدل ناموفق بود: $lastError');
  }
}
