import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Optional online text generation through any OpenAI-compatible endpoint
/// (OpenAI, OpenRouter, Groq, a local Ollama / LM Studio server, ...).
/// The key is stored only on the device.
class CloudAi {
  static const _kBase = 'ai_base', _kKey = 'ai_key', _kModel = 'ai_model';

  static Future<(String base, String key, String model)> load() async {
    final p = await SharedPreferences.getInstance();
    return (
      p.getString(_kBase) ?? 'https://api.openai.com/v1',
      p.getString(_kKey) ?? '',
      p.getString(_kModel) ?? 'gpt-4o-mini',
    );
  }

  static Future<void> save(String base, String key, String model) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kBase, base.trim());
    await p.setString(_kKey, key.trim());
    await p.setString(_kModel, model.trim());
  }

  static Future<bool> get configured async {
    final c = await load();
    return c.$2.isNotEmpty || c.$1.contains('localhost') || c.$1.contains('192.168.');
  }

  /// Returns several short Persian caption ideas.
  static Future<List<String>> captions({required String topic, List<String> sceneLabels = const []}) async {
    final (base, key, model) = await load();
    final scene = sceneLabels.isEmpty ? '' : 'اجزای تصویر: ${sceneLabels.join('، ')}.';
    final body = jsonEncode({
      'model': model,
      'temperature': .9,
      'messages': [
        {
          'role': 'system',
          'content': 'تو یک نویسنده‌ی خلاق فارسی برای عکس‌نوشته‌های اینستاگرام هستی. '
              'متن‌ها کوتاه، احساسی، روان و بدون غلط املایی باشند. هر متن حداکثر ۴ خط کوتاه. '
              'فقط خود متن‌ها را بنویس و آن‌ها را با یک خط شامل --- از هم جدا کن.'
        },
        {
          'role': 'user',
          'content': '۵ عکس‌نوشته درباره‌ی «$topic» بنویس. $scene',
        },
      ],
    });
    final uri = Uri.parse('${base.replaceAll(RegExp(r'/+$'), '')}/chat/completions');
    final res = await http
        .post(uri,
            headers: {
              'Content-Type': 'application/json',
              if (key.isNotEmpty) 'Authorization': 'Bearer $key',
            },
            body: body)
        .timeout(const Duration(seconds: 60));
    if (res.statusCode != 200) {
      throw Exception('خطای سرویس هوش مصنوعی (${res.statusCode})');
    }
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final text = (((j['choices'] as List).first as Map)['message'] as Map)['content'] as String;
    return text
        .split(RegExp(r'\n?\s*-{3,}\s*\n?'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }
}
