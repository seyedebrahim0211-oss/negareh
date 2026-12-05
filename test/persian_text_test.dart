import 'package:flutter_test/flutter_test.dart';
import 'package:negareh/core/persian_text.dart';

void main() {
  test('normalizes Persian while preserving line breaks', () {
    expect(normalizePersian('مي روم !\nكتاب ها 12٣'), 'می‌روم!\nکتاب‌ها ۱۲۳');
  });
  test('maps ranked scene labels to Persian hashtags', () {
    expect(sceneHashtags(['sea', 'other', 'nature']), ['#آب_و_آسمان', '#طبیعت']);
  });
}
