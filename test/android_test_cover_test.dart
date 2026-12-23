import 'package:biblionantes/models/book.dart';
import 'package:biblionantes/widgets/book_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/android_test_cover.dart';

void main() {
  testWidgets(
    'a local book cover replaces the network provider at render time',
    (tester) async {
      const book = Book(
        id: 'offline-cover-test',
        title: 'Couverture locale',
        imageURL: 'https://example.invalid/cover.png',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: BookCoverOverride(
            buildCover: (_) => Image.memory(androidTestCover),
            child: const BookCard(book: book),
          ),
        ),
      );
      final image = tester.widget<Image>(find.byType(Image));
      expect(image.image, isA<MemoryImage>());
      expect((image.image as MemoryImage).bytes, same(androidTestCover));
      expect(tester.takeException(), isNull);
    },
  );
}
