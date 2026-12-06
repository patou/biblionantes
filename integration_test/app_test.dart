import 'package:biblionantes/main.dart' as app;
import 'package:biblionantes/repositories/inmedia_interceptor.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'fake_catalogue.dart';

/// Parcours de l'application avec de fausses reponses du catalogue.
/// Aucune action de reservation ni de renouvellement n'est declenchee.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> shot(WidgetTester tester, String name) async {
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();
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
    await tester.pumpAndSettle();
    await shot(tester, '01-recherche');

    await tester.enterText(find.byType(TextField), 'dragons');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await shot(tester, '02-resultats');

    await tester.tap(find.text("L'étoile des dragons").first);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await shot(tester, '03-detail-ou-le-trouver');
    await tester.tap(find.text('En savoir plus'));
    await tester.pumpAndSettle();
    await shot(tester, '04-detail-en-savoir-plus');
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mes cartes'));
    await tester.pumpAndSettle();
    await shot(tester, '05-cartes-vide');
    await tester.tap(find.text('Ajouter une carte'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Carte de démonstration');
    await tester.enterText(fields.at(1), '1234567890');
    await tester.enterText(fields.at(2), '01012000');
    await tester.pumpAndSettle();
    await shot(tester, '06-ajout-carte');
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await shot(tester, '07-cartes');

    await tester.tap(find.text('Livres empruntés'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await shot(tester, '08-emprunts');

    await tester.tap(find.text('Reservations'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await shot(tester, '09-reservations');
  });
}
