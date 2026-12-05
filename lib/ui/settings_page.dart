import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/ai/cloud_ai.dart';
import '../core/ai/model_manager.dart';
import '../core/config.dart';
import '../core/updater.dart';
import 'tools/model_download.dart';
import 'widgets/common.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final base = TextEditingController();
  final key = TextEditingController();
  final model = TextEditingController();
  String version = '';
  bool autoUpdate = true;
  final Map<String, bool> ready = {};
  bool checking = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final (b, k, m) = await CloudAi.load();
    base.text = b;
    key.text = k;
    model.text = m;
    version = await Updater.currentVersion();
    final p = await SharedPreferences.getInstance();
    autoUpdate = p.getBool('auto_update') ?? true;
    for (final m in ModelManager.all) {
      ready[m.id] = await ModelManager.isReady(m);
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    base.dispose();
    key.dispose();
    model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(backgroundColor: kBg, title: const Text('تنظیمات')),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        _card('مدل‌های هوش مصنوعی آفلاین', [
          for (final m in ModelManager.all)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(m.title),
              subtitle: Text('${m.description}\nحجم: حدود ${m.approxMb} مگابایت'),
              isThreeLine: true,
              trailing: ready[m.id] == true
                  ? Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.check_circle, color: Colors.greenAccent),
                      if (m.bundledAsset == null)
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            await ModelManager.delete(m);
                            _load();
                          },
                        ),
                    ])
                  : FilledButton.tonal(
                      onPressed: () async {
                        await downloadModelDialog(context, m);
                        _load();
                      },
                      child: const Text('دانلود'),
                    ),
            ),
          const Text(
            'ویژگی‌های آفلاین دیگر: اصلاح رنگ خودکار، استخراج پالت رنگ، پیشنهاد جای متن، '
            'تشخیص صحنه (ML Kit) و پیشنهاد شعر و متن.',
            style: TextStyle(fontSize: 12, color: Colors.white54),
          ),
        ]),
        _card('هوش مصنوعی آنلاین (اختیاری)', [
          const Text(
            'برای تولید متن خلاقانه با مدل‌های زبانی. با هر سرویس سازگار با OpenAI کار می‌کند '
            '(OpenAI، OpenRouter، Groq یا سرور محلی Ollama / LM Studio). کلید فقط روی گوشی ذخیره می‌شود.',
            style: TextStyle(fontSize: 12, color: Colors.white60),
          ),
          const SizedBox(height: 8),
          TextField(controller: base, decoration: const InputDecoration(labelText: 'آدرس API'), textDirection: TextDirection.ltr),
          TextField(
            controller: key,
            decoration: const InputDecoration(labelText: 'کلید API'),
            obscureText: true,
            textDirection: TextDirection.ltr,
          ),
          TextField(controller: model, decoration: const InputDecoration(labelText: 'نام مدل'), textDirection: TextDirection.ltr),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: () async {
              await CloudAi.save(base.text, key.text, model.text);
              if (mounted) toast(context, 'ذخیره شد');
            },
            child: const Text('ذخیره'),
          ),
        ]),
        _card('بروزرسانی', [
          Text('نسخه‌ی فعلی: $version'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('بررسی خودکار نسخه‌ی جدید'),
            value: autoUpdate,
            onChanged: (v) async {
              final p = await SharedPreferences.getInstance();
              await p.setBool('auto_update', v);
              setState(() => autoUpdate = v);
            },
          ),
          FilledButton.icon(
            icon: checking
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.system_update),
            label: const Text('بررسی بروزرسانی'),
            onPressed: checking
                ? null
                : () async {
                    setState(() => checking = true);
                    try {
                      final u = await Updater.check();
                      if (!mounted) return;
                      if (u == null) {
                        toast(context, 'شما آخرین نسخه را دارید ✅');
                      } else {
                        await Updater.showUpdateDialog(context, u);
                      }
                    } catch (e) {
                      if (mounted) toast(context, 'خطا در اتصال: $e');
                    } finally {
                      if (mounted) setState(() => checking = false);
                    }
                  },
          ),
        ]),
        _card('درباره', [
          const Text('${AppConfig.appName} — عکس‌نوشته‌ساز هوشمند فارسی'),
          const SelectableText(AppConfig.repoUrl, style: TextStyle(color: kGold, fontSize: 12)),
          const SizedBox(height: 6),
          const Text(
            'فونت‌ها با مجوز آزاد SIL OFL. مدل‌ها: LaMa (Apache-2.0) و U²-Net (Apache-2.0).',
            style: TextStyle(fontSize: 11, color: Colors.white54),
          ),
        ]),
      ]),
    );
  }

  Widget _card(String title, List<Widget> children) => Card(
        color: kSurface,
        margin: const EdgeInsets.only(bottom: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: kGold)),
            const SizedBox(height: 8),
            ...children,
          ]),
        ),
      );
}
