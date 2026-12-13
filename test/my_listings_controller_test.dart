import 'dart:async';

import 'package:bookswap/features/profile/my_listings.dart';
import 'package:bookswap/models/book.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'initial timeout ends loading and recovery replaces it with empty CTA',
    (tester) async {
      final stream = StreamController<List<Book>>.broadcast();

      final controller = MyListingsController(
        () => stream.stream,
        wait: const Duration(seconds: 1),
      );

      var sell = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MyListingsView(
              controller: controller,
              onSell: () => sell = true,
              onOpen: (_) {},
              onEdit: (_) {},
              onDelete: (_) {},
              deleting: const {},
            ),
          ),
        ),
      );

      expect(
        find.byType(LinearProgressIndicator),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 1));

      expect(
        find.byType(LinearProgressIndicator),
        findsNothing,
      );

      expect(find.text('Retry'), findsOneWidget);

      stream.add([]);
      await tester.pump();

      expect(find.text('No listings yet'), findsOneWidget);

      await tester.tap(find.text('Sell a book'));

      expect(sell, isTrue);

      await tester.pumpWidget(const SizedBox());

      controller.dispose();

      unawaited(stream.close());

      await tester.pump();
    },
  );

  testWidgets(
    'Firestore errors stop loading; retry creates a fresh subscription',
    (tester) async {
      final first = StreamController<List<Book>>.broadcast();
      final next = StreamController<List<Book>>.broadcast();

      var requests = 0;

      final controller = MyListingsController(
        () => requests++ == 0 ? first.stream : next.stream,
        wait: const Duration(seconds: 1),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MyListingsView(
              controller: controller,
              onSell: () {},
              onOpen: (_) {},
              onEdit: (_) {},
              onDelete: (_) {},
              deleting: const {},
            ),
          ),
        ),
      );

      first.addError(StateError('permission-denied'));

      await tester.pump();

      expect(
        find.text('Couldn’t load your listings'),
        findsOneWidget,
      );

      expect(
        find.byType(LinearProgressIndicator),
        findsNothing,
      );

      await tester.tap(find.text('Retry'));

      await tester.pump();

      expect(requests, 2);

      expect(
        find.byType(LinearProgressIndicator),
        findsOneWidget,
      );

      next.add([]);

      await tester.pump();
      await tester.pump(const Duration(seconds: 3));

      expect(find.text('No listings yet'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);

      await tester.pumpWidget(const SizedBox());

      controller.dispose();

      unawaited(first.close());
      unawaited(next.close());

      await tester.pump();
    },
  );
}
