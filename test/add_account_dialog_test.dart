import 'package:biblionantes/bloc/library_card/library_card_bloc.dart';
import 'package:biblionantes/models/summery_account.dart';
import 'package:biblionantes/repositories/account_repository.dart';
import 'package:biblionantes/widgets/add_account_dialog.dart';
import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _RecordingRepository extends LibraryCardRepository {
  _RecordingRepository() : super(createClient: Dio.new);

  final submittedLogins = <String>[];

  @override
  Stream<List<LibraryCard>> getLibraryCards() => const Stream.empty();

  @override
  Future<AuthentInfo> addLibraryCards(
    String name,
    String login,
    String pass,
  ) async {
    submittedLogins.add(login);
    return AuthentInfo(token: 'test-token', login: login, userId: 'test-user');
  }
}

Future<_RecordingRepository> _openDialog(WidgetTester tester) async {
  final repository = _RecordingRepository();
  final bloc = LibraryCardBloc(accountRepository: repository);
  addTearDown(bloc.close);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => BlocProvider.value(
                value: bloc,
                child: const AddAccountDialog(),
              ),
            ),
            child: const Text('Ouvrir le formulaire'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Ouvrir le formulaire'));
  await tester.pumpAndSettle();
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), 'Carte fictive');
  await tester.enterText(fields.at(2), 'mot-de-passe-fictif');
  return repository;
}

Future<void> _submit(WidgetTester tester, String number) async {
  await tester.enterText(find.byType(TextFormField).at(1), number);
  await tester.tap(find.widgetWithText(ElevatedButton, 'Ajouter'));
  await tester.pumpAndSettle();
}

void main() {
  for (final number in [
    '1234567890',
    '12345678901',
    '1234567890123',
    '00001234567890',
  ]) {
    testWidgets('transmet $number sans modifier la saisie', (tester) async {
      final repository = await _openDialog(tester);
      await _submit(tester, number);
      expect(repository.submittedLogins, [number]);
      expect(find.byType(AddAccountDialog), findsNothing);
    });
  }

  testWidgets('refuse un numéro vide, mal dimensionné ou non numérique', (
    tester,
  ) async {
    final repository = await _openDialog(tester);
    await _submit(tester, '');
    expect(find.text('Entrez le numéro de la carte'), findsOneWidget);

    for (final number in [
      '123456789',
      '123456789012345',
      'A234567890',
      '0000A234567890',
    ]) {
      await _submit(tester, number);
      expect(
        find.text('Le numéro de carte doit contenir entre 10 et 14 chiffres.'),
        findsOneWidget,
      );
    }
    expect(repository.submittedLogins, isEmpty);
  });
}
