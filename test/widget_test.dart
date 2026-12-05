import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negareh/core/models.dart';
import 'package:negareh/ui/render/layer_views.dart';

void main() {
  test('dotless mapping keeps length and removes dots', () {
    const s = 'دختر کوچک من';
    final d = dotlessText(s);
    expect(d.length, s.length);
    expect(d.contains('خ'), isFalse);
    expect(d.contains('ن'), isFalse);
  });

  test('per-character colours follow text edits', () {
    final l = TextLayer(text: 'سلام', font: 'x');
    l.charColors[0] = Colors.red;
    l.setText('سلام دنیا');
    expect(l.charColors.length, 'سلام دنیا'.length);
    expect(l.charColors[0], Colors.red);
  });

  test('colour matrix identity', () {
    expect(ColorMatrix.fromValues(), ColorMatrix.identity());
  });
}
