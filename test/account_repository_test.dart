import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:biblionantes/models/loansbook.dart';
import 'package:biblionantes/models/summery_account.dart';
import 'package:biblionantes/repositories/account_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAdapter implements HttpClientAdapter {
  final dynamic payload;

  _FakeAdapter(this.payload);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode(payload),
      200,
      headers: {
        HttpHeaders.contentTypeHeader: ['application/json'],
      },
    );
  }
}

void main() {
  const card = LibraryCard(
    login: '1234567890',
    password: 'secret',
    userId: 'u1',
    name: 'Ma carte',
  );

  test('loadLoansListByAccount handles List response directly', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.com/'))
      ..httpClientAdapter = _FakeAdapter([
        {
          'data': {
            'seqNo': '42',
            'documentNumber': 'doc1',
            'title': 'Le Petit Prince',
            'returnDate': '15/12/2026',
            'isRenewable': true,
          },
        },
      ]);

    final repo = LibraryCardRepository(client: dio);
    repo.tokens[card.login] = '';

    final loans = await repo.loadLoansListByAccount(card);
    expect(loans, hasLength(1));
    expect(loans.first.title, 'Le Petit Prince');
    expect(loans.first.renewable, isTrue);
  });

  test('loadLoansListByAccount handles empty List response', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.com/'))
      ..httpClientAdapter = _FakeAdapter([]);

    final repo = LibraryCardRepository(client: dio);
    repo.tokens[card.login] = '';

    final loans = await repo.loadLoansListByAccount(card);
    expect(loans, isEmpty);
  });

  test('loadReservationsListByAccount handles Map with items', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.com/'))
      ..httpClientAdapter = _FakeAdapter({
        'items': [
          {
            'data': {
              'seqNo': '99',
              'title': 'Dune',
              'resvDate': '01/12/2026',
              'rank': 1,
              'branch': {'desc': 'Mediatheque', 'branchCode': 'MED'},
              'omnidexId': 'omni1',
              'statusCode': 'ReservationCard.RESV_NOT_AVAILABLE',
            },
          },
        ],
      });

    final repo = LibraryCardRepository(client: dio);
    repo.tokens[card.login] = '';

    final resvs = await repo.loadReservationsListByAccount(card);
    expect(resvs, hasLength(1));
    expect(resvs.first.title, 'Dune');
    expect(resvs.first.rank, 1);
  });

  test(
    'resolveBook populates imageURL and metadata from resolveBySeqNo',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.com/'))
        ..httpClientAdapter = _FakeAdapter({
          'resultSet': [
            {
              'id': [
                {'value': 'p::usmarcdef_0001104917'},
              ],
              'title': [
                {'value': "L'étoile des dragons."},
              ],
              'LocalNumber': [
                {'value': '0001104917'},
              ],
              'zmatIndex': [
                {'value': 'Livres'},
              ],
              'meta': {
                'creator': [
                  {'value': 'Bouyssou, Laureen [Auteur]'},
                ],
              },
              'imageSource_128': [
                {
                  'value':
                      '/in/rest/Thumb/image?id=p%3A%3Ausmarcdef_0001104917',
                },
              ],
            },
          ],
        });

      final repo = LibraryCardRepository(client: dio);
      repo.lastToken = 'tok1';

      final loans = await repo
          .loadLoansListByAccount(card)
          .catchError((_) => <LoansBook>[]);
      expect(loans, isEmpty);

      final resolved = await repo.resolveBook([
        LoansBook(
          seqNo: '1104917',
          title: "L'étoile des dragons.",
          returnDate: DateTime(2026, 12, 15),
          account: card.name,
          login: card.login,
          renewable: true,
          documentNumber: 'doc1',
        ),
      ]);

      expect(resolved, hasLength(1));
      expect(
        resolved.first.imageURL,
        'https://catalogue-bibliotheque.nantes.fr/in/rest/Thumb/image?id=p%3A%3Ausmarcdef_0001104917',
      );
      expect(resolved.first.creators, 'Bouyssou, Laureen [Auteur]');
      expect(resolved.first.type, 'Livres');
    },
  );
}
