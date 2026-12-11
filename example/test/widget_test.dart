import 'package:flutter_test/flutter_test.dart';
import 'package:fs_picker_example/main.dart';

void main() {
  testWidgets('FsPickerExampleApp renders controls', (tester) async {
    await tester.pumpWidget(const FsPickerExampleApp());
    expect(find.text('fs_picker Example'), findsOneWidget);
    expect(find.text('Pick Folder'), findsOneWidget);
    expect(find.text('Pick File'), findsOneWidget);
  });
}
