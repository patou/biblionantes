import 'dart:async';

import 'package:biblionantes/main.dart' show appTheme;
import 'package:biblionantes/models/reservation.dart';
import 'package:biblionantes/models/summery_account.dart';
import 'package:biblionantes/repositories/account_repository.dart';
import 'package:biblionantes/widgets/reserve_book_dialog.dart';
import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/screens.dart';

const _first = LibraryCard(
  login: 'card-1',
  password: 'fixture',
  userId: 'u-1',
  name: 'Carte démo A',
);
const _second = LibraryCard(
  login: 'card-2',
  password: 'fixture',
  userId: 'u-2',
  name: 'Carte démo B',
);

class _Repo extends LibraryCardRepository {
  _Repo(this.load) : super(createClient: Dio.new);

  final Future<List<ReservationChoices>> Function(LibraryCard card) load;
  final requests = <String>[];

  @override
  Future<List<ReservationChoices>> reservationChoices(
    String bookId,
    LibraryCard card,
  ) {
    expect(bookId, 'demo');
    requests.add(card.login);
    return load(card);
  }
}

const _error = 'Impossible de charger les lieux de retrait pour cette carte.';

Future<void> _open(WidgetTester tester, _Repo repo, GlobalKey key) async {
  debugDisableShadows = false;
  addTearDown(() => debugDisableShadows = true);
  tester.view.physicalSize = const Size(393, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: RepositoryProvider<LibraryCardRepository>.value(
        value: repo,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: appTheme(),
          home: const Scaffold(body: ReserveBookDialog(bookId: 'demo')),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _switch(WidgetTester tester) async {
  await tester.tap(find.byType(DropdownButtonFormField<String>).first);
  // Only advance the menu animation: a pending request may animate a spinner.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  await tester.tap(find.text(_second.name).last);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

void main() {
  setUpAll(loadRealFonts);

  testWidgets('failed choices stop loading and retry on the same card', (
    tester,
  ) async {
    var attempts = 0;
    final repo = _Repo((card) async {
      if (++attempts == 1) throw StateError('fake service error');
      return [ReservationChoices(code: 'test', name: 'Bibliothèque démo')];
    })..accounts = [_first];
    final key = GlobalKey();
    await _open(tester, repo, key);
    expect(find.text(_error), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.widgetWithText(ElevatedButton, 'Réserver'), findsNothing);
    await saveScreenshot(tester, key, '16-reservation-reessayer');
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(repo.requests, [_first.login, _first.login]);
    expect(find.text(_error), findsNothing);
    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    expect(find.text('Bibliothèque démo'), findsWidgets);
  });

  testWidgets('changing cards ignores a late response from the old card', (
    tester,
  ) async {
    final late = Completer<List<ReservationChoices>>();
    final repo = _Repo((card) {
      if (card == _first) return late.future;
      return Future.value([
        ReservationChoices(code: 'second', name: 'Lieu pour carte B'),
      ]);
    })..accounts = [_first, _second];
    await _open(tester, repo, GlobalKey());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await _switch(tester);
    late.complete([ReservationChoices(code: 'first', name: 'Lieu A tardif')]);
    await tester.pumpAndSettle();
    expect(repo.requests, [_first.login, _second.login]);
    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    expect(find.text('Lieu A tardif'), findsNothing);
    expect(find.text('Lieu pour carte B'), findsWidgets);
  });

  testWidgets('no cards do not trigger a request', (tester) async {
    final repo = _Repo((_) async => throw StateError('unexpected call'));
    await _open(tester, repo, GlobalKey());
    expect(find.text('Pas de carte'), findsOneWidget);
    expect(repo.requests, isEmpty);
  });

  testWidgets('empty choices do not allow booking', (tester) async {
    final repo = _Repo((_) async => [])..accounts = [_first];
    await _open(tester, repo, GlobalKey());
    expect(
      find.text('Aucun lieu de retrait proposé pour cette carte.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Réserver'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('slow choices time out and can be retried', (tester) async {
    final pending = Completer<List<ReservationChoices>>();
    final repo = _Repo((_) => pending.future)..accounts = [_first];
    await _open(tester, repo, GlobalKey());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(seconds: 26));
    await tester.pump();
    expect(find.text(_error), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
    pending.complete([]);
    await tester.pump();
    expect(find.text(_error), findsOneWidget);
  });
}
