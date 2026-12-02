import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:biblionantes/repositories/search.dart';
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
  test('SearchRepository.info handles subjectGeneral as Map', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.com/'))
      ..httpClientAdapter = _FakeAdapter({
        'collectionData': {
          'abstract': 'Un resume',
          'descriptionPhysical': '62 p.',
          'noteTargetAudience': 'A partir de 7 ans',
          'relationSetLevel': {'DocumentCaption': 'Les licornes de Cristalia'},
          'subjectGeneral': {
            'Answer': 'Livres-jeux',
            'DocumentCaption': 'Livres-jeux',
          },
        },
      });

    final repo = SearchRepository(client: dio);
    final details = await repo.info('73533/pf0001104917');

    expect(
      details.map((d) => '${d.display}:${d.value}').toList(),
      containsAll([
        'Résumé:Un resume',
        'Description:62 p.',
        'Public concerné:A partir de 7 ans',
        'Titre de la série:Les licornes de Cristalia',
        'Sujet:Livres-jeux',
      ]),
    );
  });

  test('SearchRepository.info handles subjectGeneral as List', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.com/'))
      ..httpClientAdapter = _FakeAdapter({
        'collectionData': {
          'subjectGeneral': [
            {'DocumentCaption': 'Fantasy'},
            {'DocumentCaption': 'Jeunesse'},
          ],
        },
      });

    final repo = SearchRepository(client: dio);
    final details = await repo.info('73533/pf0001104917');

    expect(details, hasLength(1));
    expect(details.first.display, 'Sujet');
    expect(details.first.value, 'Fantasy, Jeunesse');
  });
}
