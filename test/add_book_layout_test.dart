import 'package:bookswap/screens/add_edit_book_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the publish button validates fields in off-screen sections',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(370, 730));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: AddEditBookScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Add a cover photo'), findsOneWidget);
    await tester.tap(find.text('Publish listing'));
    await tester.pumpAndSettle();
    expect(find.text('Title is required'), findsOneWidget);
    expect(find.text('Location is required'), findsOneWidget);
    expect(find.text('Enter a valid price'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
