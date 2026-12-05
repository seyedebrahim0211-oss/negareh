import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negareh/core/models.dart';
import 'package:negareh/data/templates.dart';
import 'package:negareh/ui/editor/editor_page.dart';

void main() {
  for (final isText in [true, false]) {
    testWidgets('hold, delete and undo a ${isText ? "text" : "graphic"} layer', (tester) async {
      final layer = isText ? TextLayer(text: 'سلام', font: 'sans-serif')
          : IconLayer(iconId: 'star8');
      final template = TemplateDef('test', 'طرح', const [Colors.black, Colors.blue], () => [layer]);
      await tester.pumpWidget(MaterialApp(home: EditorPage(template: template)));
      await tester.pumpAndSettle();
      final target = find.byKey(ValueKey(layer.id));
      await tester.longPress(target);
      await tester.pumpAndSettle();
      await tester.tap(find.text('حذف لایه'));
      await tester.pumpAndSettle();
      expect(target, findsNothing);
      await tester.tap(find.byTooltip('واگرد'));
      await tester.pumpAndSettle();
      expect(target, findsOneWidget);
    });
  }
}
