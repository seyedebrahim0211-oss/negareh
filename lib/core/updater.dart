import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';

class UpdateInfo {
  final String version;
  final int build;
  final String notes;
  final String apkUrl;
  final int size;
  UpdateInfo(this.version, this.build, this.notes, this.apkUrl, this.size);
}

/// Self-update from GitHub Releases: every push to main builds a signed APK
/// and publishes release `v1.0.<build>`; the app compares build numbers.
class Updater {
  static Future<int> currentBuild() async {
    final info = await PackageInfo.fromPlatform();
    return int.tryParse(info.buildNumber) ?? 0;
  }

  static Future<String> currentVersion() async {
    final info = await PackageInfo.fromPlatform();
    return '${info.version} (${info.buildNumber})';
  }

  static Future<UpdateInfo?> check() async {
    final res = await http.get(Uri.parse(AppConfig.latestReleaseApi),
        headers: {'Accept': 'application/vnd.github+json'}).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) return null;
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final tag = (j['tag_name'] as String? ?? '').replaceFirst('v', '');
    final build = int.tryParse(tag.split('.').last) ?? 0;
    final assets = (j['assets'] as List? ?? []).cast<Map<String, dynamic>>();
    final apk = assets.where((a) => (a['name'] as String).endsWith('.apk')).toList();
    if (apk.isEmpty) return null;
    if (build <= await currentBuild()) return null;
    return UpdateInfo(tag, build, j['body'] as String? ?? '', apk.first['browser_download_url'] as String,
        (apk.first['size'] as num?)?.toInt() ?? 0);
  }

  static Future<File> download(UpdateInfo u, void Function(double) onProgress) async {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/negareh-${u.version}.apk');
    final client = http.Client();
    try {
      final res = await client.send(http.Request('GET', Uri.parse(u.apkUrl)));
      if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
      final total = res.contentLength ?? u.size;
      var got = 0;
      final sink = f.openWrite();
      try {
      await for (final c in res.stream.timeout(const Duration(seconds: 45))) {
        sink.add(c);
        got += c.length;
        if (total > 0) onProgress(got / total);
      }
      } finally {
        await sink.close();
      }
      if (got == 0 || (u.size > 0 && got != u.size)) {
        await f.delete();
        throw const FormatException();
      }
      return f;
    } finally {
      client.close();
    }
  }

  static Future<void> install(File apk) async {
    final result = await OpenFilex.open(apk.path, type: 'application/vnd.android.package-archive');
    if (result.type != ResultType.done) throw StateError(result.message);
  }

  /// Silent daily check on startup; shows a dialog when there is an update.
  static Future<void> autoCheck(BuildContext context) async {
    final p = await SharedPreferences.getInstance();
    if (!(p.getBool('auto_update') ?? true)) return;
    final last = p.getInt('last_update_check') ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - last < const Duration(hours: 12).inMilliseconds) return;
    await p.setInt('last_update_check', now);
    try {
      final u = await check();
      if (u != null && context.mounted) await showUpdateDialog(context, u);
    } catch (_) {}
  }

  static Future<void> showUpdateDialog(BuildContext context, UpdateInfo u) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _UpdateDialog(u),
    );
  }
}

class _UpdateDialog extends StatefulWidget {
  final UpdateInfo u;
  const _UpdateDialog(this.u);
  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  double? progress;
  String? error;

  Future<void> _go() async {
    setState(() {
      progress = 0;
      error = null;
    });
    try {
      final f = await Updater.download(widget.u, (p) { if (mounted) setState(() => progress = p); });
      await Updater.install(f);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        error = 'دانلود یا باز کردن فایل نصب انجام نشد. اتصال اینترنت و اجازهٔ نصب را بررسی کنید.';
        progress = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mb = widget.u.size / 1024 / 1024;
    return AlertDialog(
      title: Text('نسخه‌ی جدید نگاره ${widget.u.version}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (mb > 0) Text('حجم: ${mb.toStringAsFixed(1)} مگابایت'),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 180),
            child: SingleChildScrollView(child: Text(widget.u.notes, style: const TextStyle(fontSize: 13))),
          ),
          if (progress != null) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(value: progress),
            Text('${(progress! * 100).toStringAsFixed(0)}٪'),
          ],
          if (error != null) Text(error!, style: const TextStyle(color: Colors.redAccent)),
        ],
      ),
      actions: [
        TextButton(onPressed: progress != null ? null : () => Navigator.pop(context), child: const Text('بعداً')),
        FilledButton(onPressed: progress != null ? null : _go, child: const Text('بروزرسانی')),
      ],
    );
  }
}
