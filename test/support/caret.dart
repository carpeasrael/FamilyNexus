import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Erwartet, dass die Schreibmarke des einzigen Eingabefelds ganz im Feld und oberhalb von [bottom] steht: Was getippt
/// wird, ist zu sehen (#626).
void expectCaretVisible(WidgetTester tester, {required double bottom}) {
  final state = tester.state<EditableTextState>(find.byType(EditableText));
  final render = state.renderEditable;
  final local = render.getLocalRectForCaret(state.textEditingValue.selection.extent);
  final caret = local.shift(render.localToGlobal(Offset.zero));
  final field = tester.getRect(find.byType(TextField));
  expect(caret.top, greaterThanOrEqualTo(field.top), reason: 'Schreibmarke $caret, Feld $field');
  expect(caret.bottom, lessThanOrEqualTo(field.bottom), reason: 'Schreibmarke $caret, Feld $field');
  expect(field.bottom, lessThanOrEqualTo(bottom));
}
