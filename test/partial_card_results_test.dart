import 'package:biblionantes/models/summery_account.dart';
import 'package:biblionantes/pages/loanspage.dart';
import 'package:biblionantes/pages/reservationpage.dart';
import 'package:biblionantes/repositories/account_repository.dart';
import 'package:biblionantes/repositories/inmedia_interceptor.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_catalogue.dart';
import 'support/screens.dart';

const claire = LibraryCard(
  login: '1234567890',
  password: '01012000',
  userId: 'demo-claire',
  name: 'Carte de Claire',
);
const lucas = LibraryCard(
  login: '9876543210',
  password: '01012015',
  userId: 'demo-lucas',
  name: 'Carte de Lucas',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadRealFonts);

  for (final loans in [true, false]) {
    final label = loans ? 'Emprunts' : 'Réservations';
    final validBook = loans
        ? 'Mathilde et le grand voilier'
        : "Les jardins de l'île";
    final otherBook = loans
        ? 'Les contes du marais'
        : 'Voyage au bord de la Loire';
    const warning = 'Impossible de charger la carte : Carte de Lucas';
    final emptyLabel = loans
        ? 'Aucun emprunt à afficher'
        : 'Aucune réservation à afficher';

    Future<void> show(
      WidgetTester tester,
      LibraryCardRepository repository,
      GlobalKey key,
    ) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepositoryProvider.value(
          value: repository,
          child: MaterialApp(
            theme: ThemeData(useMaterial3: false, primarySwatch: Colors.blue),
            home: RepaintBoundary(
              key: key,
              child: loans ? const LoansPage() : const ReservationPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      '$label : affiche la carte valide, signale l’autre et permet de réessayer',
      (tester) async {
        final fake = FakeCatalogue()..failMetadata = true;
        if (loans) {
          fake.rejectedLogins.add(lucas.login);
        } else {
          fake.failedAccountPages.add(lucas.login);
        }
        final repository = LibraryCardRepository(
          client: createCatalogueDio(adapter: fake),
        )..accounts = [lucas, claire];
        final key = GlobalKey();
        await show(tester, repository, key);

        expect(find.text(validBook), findsOneWidget);
        expect(find.text(otherBook), findsNothing);
        expect(find.text(warning), findsOneWidget);
        expect(find.text('Une erreur est apparue'), findsNothing);
        await saveScreenshot(
          tester,
          key,
          loans
              ? '14-emprunts-carte-indisponible'
              : '15-reservations-carte-indisponible',
        );

        if (loans) {
          await tester.tap(find.byIcon(Icons.sort));
          await tester.pumpAndSettle();
          await tester.tap(
            find.widgetWithText(ListTile, 'Date de retour').last,
          );
          await tester.pumpAndSettle();
          expect(find.text(warning), findsOneWidget);
        }

        fake.rejectedLogins.clear();
        fake.failedAccountPages.clear();
        await tester.tap(find.byTooltip('Réessayer'));
        await tester.pumpAndSettle();
        expect(find.text(validBook), findsOneWidget);
        expect(find.text(otherBook), findsOneWidget);
        expect(find.text(warning), findsNothing);
      },
    );

    testWidgets(
      '$label : distingue toutes les cartes en erreur d’une liste vide',
      (tester) async {
        final fake = FakeCatalogue()
          ..rejectedLogins.addAll([claire.login, lucas.login]);
        final repository = LibraryCardRepository(
          client: createCatalogueDio(adapter: fake),
        )..accounts = [claire, lucas];
        await show(tester, repository, GlobalKey());

        expect(
          find.text(
            'Impossible de charger 2 cartes : Carte de Claire, Carte de Lucas',
          ),
          findsOneWidget,
        );
        expect(find.text(emptyLabel), findsOneWidget);
        expect(find.byTooltip('Réessayer'), findsOneWidget);
      },
    );
  }
}
