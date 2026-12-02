import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:biblionantes/repositories/inmedia_interceptor.dart';
import 'package:biblionantes/repositories/search.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) onFetch;

  _FakeAdapter(this.onFetch);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => onFetch(options);
}

void main() {
  test(
    'createCatalogueDio registers InMediaInterceptor before CookieManager',
    () {
      final dio = createCatalogueDio();
      final interceptorTypes = dio.interceptors
          .map((i) => i.runtimeType)
          .toList();
      expect(
        interceptorTypes,
        containsAllInOrder([InMediaInterceptor, CookieManager]),
      );
    },
  );

  test(
    'first request sends JSESSIONID cookie retrieved from settings.js',
    () async {
      final jar = CookieJar();
      String? sentCookie;
      String? sentAuth;
      String? sentMicrosite;

      final bootstrap = Dio(BaseOptions(baseUrl: catalogueHost))
        ..httpClientAdapter = _FakeAdapter((options) async {
          return ResponseBody.fromString(
            'var mobileSettings = {"mainsite":"site-1","ckSite":"ck-1"};',
            200,
            headers: {
              HttpHeaders.contentTypeHeader: ['application/javascript'],
              HttpHeaders.setCookieHeader: [
                'JSESSIONID=TESTSESSION123; Path=/; Secure; HttpOnly',
              ],
            },
          );
        })
        ..interceptors.add(CookieManager(jar));

      final dio = Dio(BaseOptions(baseUrl: '$catalogueHost/in/rest/api/'))
        ..httpClientAdapter = _FakeAdapter((options) async {
          sentCookie = options.headers[HttpHeaders.cookieHeader] as String?;
          sentAuth = options.headers['X-InMedia-Authorization'] as String?;
          sentMicrosite = options.headers['X-microsite-id'] as String?;
          return ResponseBody.fromString(
            jsonEncode({'maxScore': 0.0, 'numHits': 0}),
            200,
            headers: {
              HttpHeaders.contentTypeHeader: ['application/json'],
            },
          );
        })
        ..interceptors.addAll([
          InMediaInterceptor(bootstrap),
          CookieManager(jar),
        ]);

      final repo = SearchRepository(client: dio);
      final results = await repo.search('harry');

      expect(results, isEmpty);
      expect(sentCookie, 'JSESSIONID=TESTSESSION123');
      expect(sentAuth, startsWith('Bearer null ck-1 '));
      expect(sentMicrosite, 'site-1');
    },
  );
}
