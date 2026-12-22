import 'package:biblionantes/main.dart' as app;
import 'package:biblionantes/repositories/inmedia_interceptor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_catalogue.dart';
import 'support/screens.dart';

/// Captures pour le Play Store, en 9:16, dans store-screenshots/NOM-APPAREIL/.
/// Donnees fictives uniquement. Aucune reservation ni renouvellement.
/// Telephone : 1080x1920. Tablette 7" : 1440x2560. Tablette 10" : 1800x3200
/// (Play Console : cotes entre 1080 et 7680 px pour les tablettes).
class Appareil {
  const Appareil(this.dossier, this.largeur, this.hauteur, this.ratio);
  final String dossier;
  final double largeur; // pixels logiques
  final double hauteur;
  final double ratio;
}

const appareils = [
  Appareil('telephone', 405, 720, 8 / 3),
  Appareil('tablette-7', 720, 1280, 2),
  Appareil('tablette-10', 900, 1600, 2),
];

Future<void> settle(WidgetTester tester, [int tenths = 10]) async {
  for (var i = 0; i < tenths; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadRealFonts);

  for (final a in appareils) {
    testWidgets('captures Play Store : ${a.dossier}', (tester) async {
      debugDisableShadows = false;
      WidgetsApp.debugAllowBannerOverride = false; // pas de bandeau DEBUG
      addTearDown(() {
        debugDisableShadows = true;
        WidgetsApp.debugAllowBannerOverride = true;
      });
      mockSecureStorage(binding);
      tester.view.physicalSize = Size(a.largeur * a.ratio, a.hauteur * a.ratio);
      tester.view.devicePixelRatio = a.ratio;
      addTearDown(tester.view.reset);
      await withFakeCovers(() => parcours(tester, a));
    });
  }
}

Future<void> parcours(WidgetTester tester, Appareil a) async {
  final key = GlobalKey();
  var n = 0;
  Future<void> shot(String nom) => saveScreenshot(
    tester,
    key,
    '${(++n).toString().padLeft(2, '0')}-$nom',
    dir: 'store-screenshots/${a.dossier}',
    pixelRatio: a.ratio,
  );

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

  // Les deux cartes d'abord (necessaire aux emprunts et reservations).
  await tester.tap(find.text('Mes cartes'));
  await settle(tester);
  for (final c in [
    ('Carte de Claire', '1234567890', '01012000'),
    ('Carte de Lucas', '9876543210', '01012015'),
  ]) {
    await tester.tap(find.text('Ajouter une carte'));
    await settle(tester);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), c.$1);
    await tester.enterText(fields.at(1), c.$2);
    await tester.enterText(fields.at(2), c.$3);
    await settle(tester);
    await tester.tap(find.text('Ajouter'));
    await settle(tester, 15);
  }

  await tester.tap(find.text('Recherche'));
  await settle(tester);
  await tester.enterText(find.byType(TextField), 'loire');
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await settle(tester, 15);
  await shot('recherche');

  await tester.tap(find.text('Le dernier phare').first);
  await settle(tester, 15);
  await shot('detail');
  await tester.pageBack();
  await settle(tester);

  await tester.tap(find.text('Mes cartes'));
  await settle(tester, 15);
  await shot('cartes');
  await tester.tap(find.text('Carte de Claire'));
  await settle(tester, 15);
  // Fait defiler pour que le code-barre soit visible sur les petits ecrans.
  await tester.drag(find.text('Carte de Claire'), Offset(0, -a.hauteur * 0.2));
  await settle(tester, 10);
  await shot('code-barre');

  await tester.tap(find.text('Livres empruntés'));
  await settle(tester, 15);
  await shot('emprunts-par-carte');
  await tester.tap(find.byIcon(Icons.sort));
  await settle(tester);
  await tester.tap(find.widgetWithText(ListTile, 'Date de retour').last);
  await settle(tester, 15);
  await shot('emprunts-par-date');

  await tester.tap(find.byIcon(Icons.library_add_check_outlined));
  await settle(tester);
  await tester.tap(find.text('Mathilde et le grand voilier').last);
  await settle(tester);
  await shot('verifier-les-livres');

  await tester.tap(find.text('Reservations'));
  await settle(tester, 15);
  await shot('reservations');
}
