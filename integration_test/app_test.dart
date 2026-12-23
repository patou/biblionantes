import 'package:biblionantes/main.dart' as app;
import 'package:biblionantes/repositories/inmedia_interceptor.dart';
import 'package:biblionantes/widgets/book_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/support/android_test_cover.dart';
import '../test/support/fake_catalogue.dart';

/// Parcours leger sur emulateur (les tests detailles sont dans test/screens_test.dart).
/// Parcours de l'application avec de fausses reponses du catalogue.
/// Aucune action de reservation ni de renouvellement n'est declenchee.
/// pumpAndSettle ne finit jamais ici (animations en continu, par exemple un
/// indicateur de chargement) : on avance le temps de facon fixe.
Future<void> settle(WidgetTester tester, [int tenths = 20]) async {
  for (var i = 0; i < tenths; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  var converted = false;
  Future<void> shot(WidgetTester tester, String name) async {
    await settle(tester, 5);
    if (!converted) {
      // A appeler une seule fois.
      await binding.convertFlutterSurfaceToImage();
      converted = true;
      await settle(tester, 10);
    }
    await binding.takeScreenshot(name);
  }

  testWidgets('parcours leger : recherche, resultats, cartes', (tester) async {
    app.dio = createCatalogueDio(adapter: FakeCatalogue());
    await tester.pumpWidget(
      BookCoverOverride(
        buildCover: (_) => Image.memory(androidTestCover),
        child: app.BiblioNantesApp(),
      ),
    );
    await settle(tester, 10);
    await shot(tester, '01-recherche');

    await tester.enterText(find.byType(TextField), 'loire');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester, 15);
    expect(
      find.byWidgetPredicate((w) => w is Image && w.image is MemoryImage),
      findsWidgets,
    );
    expect(
      find.byWidgetPredicate((w) => w is Image && w.image is NetworkImage),
      findsNothing,
    );
    await shot(tester, '02-resultats');

    await tester.tap(find.text('Mes cartes'));
    await settle(tester, 10);
    await shot(tester, '03-cartes');
  });
}
