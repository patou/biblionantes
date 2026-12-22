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
    tester.view.physicalSize = const Size(800, 1900);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    // Les couvertures sont des images fictives dessinees pour les tests.
    await withFakeCovers(() => parcours(tester, binding));
  });
}

Future<void> parcours(
  WidgetTester tester,
  TestWidgetsFlutterBinding binding,
) async {
  final key = GlobalKey();
  final adapter = FakeCatalogue()..bindTokensToSession = true;
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: app.BiblioNantesApp(
        createClient: () => createCatalogueDio(adapter: adapter),
      ),
    ),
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

  // Deuxieme carte.
  await tester.tap(find.text('Ajouter une carte'));
  await settle(tester);
  final fields2 = find.byType(TextField);
  await tester.enterText(fields2.at(0), 'Carte de Lucas');
  await tester.enterText(fields2.at(1), '9876543210');
  await tester.enterText(fields2.at(2), '01012015');
  await settle(tester);
  await tester.tap(find.text('Ajouter'));
  await settle(tester, 15);
  await saveScreenshot(tester, key, '08-deux-cartes');

  // Carte depliee : code-barre du numero de carte pour les automates.
  await tester.tap(find.text('Carte de Claire'));
  await settle(tester, 15);
  await saveScreenshot(tester, key, '09-carte-code-barre');

  await tester.tap(find.text('Livres empruntés'));
  await settle(tester, 15);
  await saveScreenshot(tester, key, '10-emprunts-par-carte');

  await tester.tap(find.byIcon(Icons.sort));
  await settle(tester);
  await tester.tap(find.widgetWithText(ListTile, 'Date de retour').last);
  await settle(tester, 15);
  await saveScreenshot(tester, key, '11-emprunts-par-date');

  // Mode selection : cocher les livres pour verifier qu'on a tout en partant.
  await tester.tap(find.byIcon(Icons.library_add_check_outlined));
  await settle(tester);
  await tester.tap(find.text('Mathilde et le grand voilier').last);
  await settle(tester);
  await tester.tap(find.text('Les contes du marais').last);
  await settle(tester);
  await saveScreenshot(tester, key, '12-emprunts-selection');

  await tester.tap(find.text('Reservations'));
  await settle(tester, 15);
  await saveScreenshot(tester, key, '13-reservations');
}
