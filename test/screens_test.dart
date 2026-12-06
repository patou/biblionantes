import 'package:biblionantes/main.dart' as app;
import 'package:biblionantes/repositories/inmedia_interceptor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_catalogue.dart';
import 'support/screens.dart';

/// Parcours de l'application avec de fausses reponses du catalogue (donnees
/// inventees) et captures d'ecran dans screenshots/. Aucune reservation ni
/// renouvellement n'est declenche.
Future<void> settle(WidgetTester tester, [int tenths = 10]) async {
  for (var i = 0; i < tenths; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadRealFonts);

  testWidgets('recherche, detail, cartes, emprunts, reservations', (
    tester,
  ) async {
    // Par defaut flutter test dessine les ombres en aplats noirs (bordures noires).
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    mockSecureStorage(binding);
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    app.dio = createCatalogueDio(adapter: FakeCatalogue());

    // Les couvertures sont des images fictives dessinees pour les tests.
    await withFakeCovers(() => parcours(tester, binding));
  });
}

Future<void> parcours(
  WidgetTester tester,
  TestWidgetsFlutterBinding binding,
) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(key: key, child: app.BiblioNantesApp()),
  );
  await settle(tester);
  await saveScreenshot(tester, key, '01-recherche');

  await tester.enterText(find.byType(TextField), 'loire');
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await settle(tester, 15);
  await saveScreenshot(tester, key, '02-resultats');

  await tester.tap(find.text("Le dernier phare").first);
  await settle(tester, 15);
  await saveScreenshot(tester, key, '03-detail-ou-le-trouver');
  await tester.tap(find.text('En savoir plus'));
  await settle(tester);
  await saveScreenshot(tester, key, '04-detail-en-savoir-plus');
  await tester.pageBack();
  await settle(tester);

  await tester.tap(find.text('Mes cartes'));
  await settle(tester);
  await saveScreenshot(tester, key, '05-cartes-vide');
  await tester.tap(find.text('Ajouter une carte'));
  await settle(tester);
  final fields = find.byType(TextField);
  await tester.enterText(fields.at(0), 'Carte de Claire');
  await tester.enterText(fields.at(1), '1234567890');
  await tester.enterText(fields.at(2), '01012000');
  await settle(tester);
  await saveScreenshot(tester, key, '06-ajout-carte');
  await tester.tap(find.text('Ajouter'));
  await settle(tester, 15);
  await saveScreenshot(tester, key, '07-cartes');

  await tester.tap(find.text('Livres empruntés'));
  await settle(tester, 15);
  await saveScreenshot(tester, key, '08-emprunts');

  await tester.tap(find.text('Reservations'));
  await settle(tester, 15);
  await saveScreenshot(tester, key, '09-reservations');
}
