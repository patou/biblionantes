import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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
}
