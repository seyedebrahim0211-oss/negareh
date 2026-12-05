import 'package:flutter/material.dart';

import '../../core/ai/model_manager.dart';

/// Downloads a model with a progress dialog. Returns true when ready.
Future<bool> downloadModelDialog(BuildContext context, ModelInfo m) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _DownloadDialog(m),
  );
  return ok ?? false;
}

class _DownloadDialog extends StatefulWidget {
  final ModelInfo m;
  const _DownloadDialog(this.m);
  @override
  State<_DownloadDialog> createState() => _DownloadDialogState();
}

class _DownloadDialogState extends State<_DownloadDialog> {
  double p = 0;
  String? error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() {
      error = null;
      p = 0;
    });
    try {
      await ModelManager.download(widget.m, (v) {
        if (mounted) setState(() => p = v);
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('دانلود ${widget.m.title}'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        if (error == null) ...[
          LinearProgressIndicator(value: p == 0 ? null : p),
          const SizedBox(height: 10),
          Text('${(p * widget.m.approxMb).toStringAsFixed(0)} از ${widget.m.approxMb} مگابایت'),
          const SizedBox(height: 6),
          const Text('فقط یک‌بار؛ بعد از آن آفلاین کار می‌کند.', style: TextStyle(fontSize: 12)),
        ] else
          Text(error!, style: const TextStyle(color: Colors.redAccent)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('انصراف')),
        if (error != null) FilledButton(onPressed: _start, child: const Text('تلاش دوباره')),
      ],
    );
  }
}
