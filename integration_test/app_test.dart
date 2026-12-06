import 'package:biblionantes/main.dart' as app;
import 'package:biblionantes/repositories/inmedia_interceptor.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'fake_catalogue.dart';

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

  testWidgets('recherche, detail, cartes, emprunts, reservations', (
    tester,
  ) async {
    app.dio = createCatalogueDio(adapter: FakeCatalogue());
    // Les couvertures viennent du vrai site : on ignore leurs erreurs de chargement.
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.library == 'image resource service') return;
      previous?.call(details);
    };

    await tester.pumpWidget(app.BiblioNantesApp());
    await settle(tester, 10);
    await shot(tester, '01-recherche');

    await tester.enterText(find.byType(TextField), 'dragons');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester, 15);
    await shot(tester, '02-resultats');

    await tester.tap(find.text("L'étoile des dragons").first);
    await settle(tester, 15);
    await shot(tester, '03-detail-ou-le-trouver');
    await tester.tap(find.text('En savoir plus'));
    await settle(tester, 10);
    await shot(tester, '04-detail-en-savoir-plus');
    await tester.pageBack();
    await settle(tester, 10);

    await tester.tap(find.text('Mes cartes'));
    await settle(tester, 10);
    await shot(tester, '05-cartes-vide');
    await tester.tap(find.text('Ajouter une carte'));
    await settle(tester, 10);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Carte de démonstration');
    await tester.enterText(fields.at(1), '1234567890');
    await tester.enterText(fields.at(2), '01012000');
    await settle(tester, 10);
    await shot(tester, '06-ajout-carte');
    await tester.tap(find.text('Ajouter'));
    await settle(tester, 15);
    await shot(tester, '07-cartes');

    await tester.tap(find.text('Livres empruntés'));
    await settle(tester, 15);
    await shot(tester, '08-emprunts');

    await tester.tap(find.text('Reservations'));
    await settle(tester, 15);
    await shot(tester, '09-reservations');
  });
}
