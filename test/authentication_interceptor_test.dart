import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:biblionantes/network/authentication_interceptor.dart';
import 'package:biblionantes/network/dio_sessions.dart';
import 'package:biblionantes/repositories/inmedia_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _CatalogueAdapter implements HttpClientAdapter {
  int nextSession = 0;
  final authentications = <String, int>{};
  final minimumGeneration = <String, int>{};
  final sessions = <String, String>{};
  final passwords = <String>[];
  final requests = <RequestOptions>[];
  bool rejectAlways = false;
  bool expiredAsPayload = false;
  bool rejectAuthentication = false;

  @override
  void close({bool force = false}) {}

  ResponseBody json(Object data, [int status = 200]) => ResponseBody.fromString(
    jsonEncode(data),
    status,
    headers: {
      HttpHeaders.contentTypeHeader: ['application/json'],
    },
  );

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.endsWith('settings.js')) {
      return ResponseBody.fromString(
        '{"ckSite":"site","mainsite":"main"}',
        200,
        headers: {
          HttpHeaders.setCookieHeader: ['JSESSIONID=s${++nextSession}; Path=/'],
        },
      );
    }

    final cookie = options.headers[HttpHeaders.cookieHeader].toString();
    if (options.path == 'authenticate') {
      final data = jsonDecode(options.data as String) as Map<String, dynamic>;
      final card = data['username'] as String;
      passwords.add(data['password'] as String);
      authentications.update(card, (value) => value + 1, ifAbsent: () => 1);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      if (rejectAuthentication) return json({}, 401);
      sessions[cookie] = card;
      return json({
        'login': card,
        'userid': 'user-$card',
        'token': 'token-$card-${authentications[card]}',
      });
    }

    requests.add(options.copyWith());
    final authorization = options.headers['X-InMedia-Authorization'] as String;
    final token = authorization.split(' ')[1];
    if (options.path == 'public') {
      return json({'cookie': cookie, 'token': token});
    }
    final card = options.extra[cardNumberExtra] as String;
    final generation = authentications[card] ?? 0;
    final valid =
        sessions[cookie] == card &&
        token == 'token-$card-$generation' &&
        generation >= (minimumGeneration[card] ?? 0);
    if (!valid || rejectAlways) {
      return expiredAsPayload
          ? json({'errorResponse': true, 'code': 'INVALID_SESSION'})
          : json({}, 401);
    }
    return json({'cookie': cookie, 'token': token});
  }
}

void main() {
  late _CatalogueAdapter adapter;
  late DioSessions sessions;

  setUp(() {
    adapter = _CatalogueAdapter();
    sessions = DioSessions(() => createCatalogueDio(adapter: adapter));
  });
  tearDown(() => sessions.dispose());

  Options options(String? card) => Options(extra: {cardNumberExtra: card});

  test('isolates public and card cookies and reuses each token', () async {
    final first = sessions.forCardWithPassword('one', 'password');
    final second = sessions.forCardWithPassword('two', 'password');
    final results = await Future.wait([
      first.get('account', options: options('one')),
      first.get('account', options: options('one')),
      second.get('account', options: options('two')),
      sessions.publicClient.get('public', options: options(null)),
    ]);

    expect(adapter.authentications, {'one': 1, 'two': 1});
    expect(results[0].data['cookie'], results[1].data['cookie']);
    expect({
      results[0].data['cookie'],
      results[2].data['cookie'],
      results[3].data['cookie'],
    }, hasLength(3));
    expect(results[0].data['token'], 'token-one-1');
    expect(results[2].data['token'], 'token-two-1');
    expect(results[3].data['token'], 'null');
  });

  for (final payload in [false, true]) {
    test(
      'renews once for simultaneous expired requests (payload: $payload)',
      () async {
        final client = sessions.forCardWithPassword('one', 'password');
        await client.get('account', options: options('one'));
        adapter.minimumGeneration['one'] = 2;
        adapter.expiredAsPayload = payload;
        final results = await Future.wait(
          List.generate(
            4,
            (_) => client.get('account', options: options('one')),
          ),
        );
        expect(adapter.authentications['one'], 2);
        expect(
          results.map((result) => result.data['token']),
          everyElement('token-one-2'),
        );
        expect(
          results.map((result) => result.data['cookie']).toSet(),
          hasLength(1),
        );
      },
    );
  }

  test('retries a signed POST with the original body', () async {
    final client = sessions.forCardWithPassword('one', 'password');
    await client.get('account', options: options('one'));
    adapter.minimumGeneration['one'] = 2;
    await client.post(
      'account',
      data: {'value': 'a b'},
      options: options('one'),
    );
    final posts = adapter.requests
        .where((request) => request.method == 'POST')
        .toList();
    expect(posts, hasLength(2));
    expect(posts[0].data, posts[1].data);
    for (final request in posts) {
      final signature = (request.headers['X-InMedia-Authorization'] as String)
          .split(' ');
      expect(signature.last, inmediaHash(request.data as String));
    }
  });

  test(
    'does not retry indefinitely when the refreshed token is rejected',
    () async {
      final client = sessions.forCardWithPassword('one', 'password');
      adapter.rejectAlways = true;
      await expectLater(
        client.get('account', options: options('one')),
        throwsA(isA<DioException>()),
      );
      expect(adapter.authentications['one'], 2);
      expect(adapter.requests, hasLength(2));
    },
  );

  test('does not retry a rejected authentication request', () async {
    final client = sessions.forCardWithPassword('one', 'password');
    adapter.rejectAuthentication = true;
    await expectLater(
      client.get('account', options: options('one')),
      throwsA(isA<DioException>()),
    );
    expect(adapter.authentications['one'], 1);
    expect(adapter.requests, isEmpty);
  });

  test('rejects a request addressed to a different card', () async {
    final client = sessions.forCardWithPassword('one', 'password');
    await expectLater(
      client.get('account', options: options('two')),
      throwsA(isA<DioException>()),
    );
    expect(adapter.authentications, isEmpty);
  });

  test(
    'uses updated credentials when they change during authentication',
    () async {
      final client = sessions.forCardWithPassword('one', 'old');
      final first = client.get('account', options: options('one'));
      while (adapter.passwords.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      sessions.forCardWithPassword('one', 'new');
      final second = client.get('account', options: options('one'));
      final results = await Future.wait([first, second]);
      expect(adapter.passwords, ['old', 'new']);
      expect(
        results.map((result) => result.data['token']),
        everyElement('token-one-2'),
      );
    },
  );

  test(
    'removing a card discards its token and cookie without affecting others',
    () async {
      final first = sessions.forCardWithPassword('one', 'password');
      final second = sessions.forCardWithPassword('two', 'password');
      final original = await first.get('account', options: options('one'));
      final other = await second.get('account', options: options('two'));

      sessions.closeCard('one');
      final replacement = sessions.forCardWithPassword('one', 'password');
      final fresh = await replacement.get('account', options: options('one'));
      final otherAgain = await second.get('account', options: options('two'));

      expect(fresh.data['cookie'], isNot(original.data['cookie']));
      expect(fresh.data['token'], 'token-one-2');
      expect(otherAgain.data['cookie'], other.data['cookie']);
      expect(adapter.authentications, {'one': 2, 'two': 1});
    },
  );
}
